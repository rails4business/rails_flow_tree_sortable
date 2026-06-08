require "test_helper"

class NodesControllerTest < ActionDispatch::IntegrationTest
  setup do
    Node.rebuild!
    @node = nodes(:one)
    @child = nodes(:two)
  end

  test "creator_world nested nodes renders creator management profile" do
    get creator_world_nodes_url(@node.creator_world)
    assert_response :success
    assert_select ".flowtree-topbar-title", text: @node.creator_world.display_name
    assert_select "h2", text: /I progetti/i
  end

  test "standalone fallback: should get show" do
    get node_url(@node)
    assert_response :success
  end

  test "public show hides management links from anonymous visitors" do
    get node_url(@node)

    assert_response :success
    assert_select "a", text: "Albero", count: 0
    assert_select "a", text: "Modifica", count: 0
  end

  test "anonymous visitor can see published public node" do
    @node.update!(status: "published", visibility: "public")

    get node_url(@node)

    assert_response :success
  end

  test "anonymous visitor opening hidden root is redirected to public creator directory" do
    @node.update!(status: "draft", visibility: "public")

    assert_nothing_raised do
      get node_url(@node)
    end

    assert_redirected_to creator_worlds_path
  end

  test "hidden root show stops after redirect without reading missing node" do
    @node.update!(status: "draft", visibility: "private")

    get node_url(@node)

    assert_redirected_to creator_worlds_path
  end

  test "visitor opening hidden child is redirected to nearest public parent" do
    @child.update!(status: "draft", visibility: "public")

    get node_url(@child)

    assert_redirected_to node_path(@node)
  end

  test "manager opening hidden public URL is redirected to nearest public page" do
    @node.update!(status: "draft", visibility: "public")

    get node_url(@node), headers: { "X-Test-Superadmin" => "false" }

    assert_redirected_to creator_worlds_path
  end

  test "anonymous visitor cannot see published private node" do
    @node.update!(status: "published", visibility: "private")

    get node_url(@node)

    assert_redirected_to creator_worlds_path
  end

  test "anonymous visitor cannot see published member node" do
    @node.update!(status: "published", visibility: "member")

    get node_url(@node)

    assert_redirected_to creator_worlds_path
  end

  test "owner can see private node in own creator_world" do
    @node.creator_world.update!(owner_type: "DummyProfile", owner_id: 10)
    @node.update!(status: "published", visibility: "private")

    get node_url(@node), headers: { "X-Test-Profile-Id" => "10" }

    assert_response :success
  end

  test "superadmin can see draft private node" do
    @node.update!(status: "draft", visibility: "private")

    get node_url(@node), headers: { "X-Test-Superadmin" => "true" }

    assert_response :success
  end

  test "public show hides inaccessible children" do
    @child.update!(status: "published", visibility: "private")

    get node_url(@node)

    assert_response :success
    assert_no_match @child.title, response.body
  end

  test "creator can create root node with nil parent" do
    assert_difference("Node.roots.count", 1) do
      post creator_world_nodes_url(@node.creator_world), params: {
        node: {
          title: "New Root",
          slug: "new-root",
          parent_id: nil,
          status: "published",
          visibility: "public"
        }
      }
    end

    created = Node.order(:id).last
    assert_nil created.parent_id
    assert_redirected_to tree_creator_world_node_path(@node.creator_world, created)
  end

  test "master domain (flowpulse.net): should see all nodes" do
    get node_url(@node), headers: { "X-Test-Domain-Host" => "flowpulse.net" }
    assert_response :success
  end

  test "client domain: should only see nodes under Current.node" do
    headers = {
      "X-Test-Domain-Host" => "client.com",
      "X-Test-Node-Id" => @node.id.to_s
    }

    # Accessing the tenant root should succeed
    get node_url(@node), headers: headers
    assert_response :success

    # Accessing the tenant child should succeed
    get node_url(@child), headers: headers
    assert_response :success
  end

  test "client domain should not bypass child visibility" do
    @child.update!(status: "published", visibility: "private")
    headers = {
      "X-Test-Domain-Host" => "client.com",
      "X-Test-Node-Id" => @node.id.to_s
    }

    get node_url(@child), headers: headers

    assert_redirected_to node_path(@node)
  end

  test "client domain breadcrumb starts from domain entry node" do
    grandchild = Node.create!(
      title: "Domain Grandchild",
      slug: "domain-grandchild",
      creator_world: @child.creator_world,
      parent: @child,
      status: "published",
      visibility: "public"
    )
    headers = {
      "X-Test-Domain-Host" => "client.com",
      "X-Test-Node-Id" => @child.id.to_s
    }

    get node_url(grandchild), headers: headers

    assert_response :success
    assert_match @child.title, response.body
    assert_match grandchild.title, response.body
    assert_no_match @node.title, response.body
    assert_no_match @child.creator_world.display_name, response.body
  end

  test "client domain should not expose private entry node to anonymous visitor" do
    @node.update!(status: "published", visibility: "private")
    headers = {
      "X-Test-Domain-Host" => "client.com",
      "X-Test-Node-Id" => @node.id.to_s
    }

    get node_url(@node), headers: headers
    assert_redirected_to creator_worlds_path
  end

  test "client domain: should not see nodes outside Current.node" do
    # Create another node belonging to a different root
    other_world = CreatorWorld.create!(name: "Other World", slug: "other-world")
    other_node = Node.create!(title: "Other Node", slug: "other-node", creator_world: other_world, status: "published")

    headers = {
      "X-Test-Domain-Host" => "client.com",
      "X-Test-Node-Id" => @node.id.to_s
    }

    # Accessing other_node (which is not in @node tree) should return 404 (not_found)
    get node_url(other_node), headers: headers
    assert_response :not_found
  end

  test "client domain with no Current.node: should not see nodes" do
    headers = {
      "X-Test-Domain-Host" => "client.com"
    }

    get node_url(@node), headers: headers
    assert_response :not_found
  end

  test "show redirects bridge node to target node" do
    target_node = Node.create!(
      title: "Target Page",
      slug: "target-page",
      creator_world: @node.creator_world,
      status: "published",
      visibility: "public"
    )
    bridge_node = Node.create!(
      title: "Bridge Page",
      slug: "bridge-page",
      creator_world: @node.creator_world,
      status: "published",
      visibility: "public",
      link_node: target_node
    )

    get node_url(bridge_node)
    assert_redirected_to node_path(target_node)
  end

  test "creator can create a bridge node" do
    post creator_world_nodes_url(@node.creator_world), params: {
      node: {
        title: "Bridge Create",
        slug: "bridge-create",
        link_node_id: @node.id,
        status: "published",
        visibility: "public"
      }
    }

    created = Node.order(:id).last
    assert_equal @node.id, created.link_node_id
    assert_redirected_to tree_creator_world_node_path(@node.creator_world, created)
  end
end

