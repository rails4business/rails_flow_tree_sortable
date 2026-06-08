require "test_helper"

class DomainsControllerTest < ActionDispatch::IntegrationTest
  setup do
    Node.rebuild!
    @world = creator_worlds(:one)
    @node = nodes(:one)
    
    # Create a test domain
    @domain = Domain.create!(
      hostname: "test-domain.com",
      creator_world: @world,
      node: @node,
      active: true,
      locale: "it"
    )
  end

  test "standalone fallback: should get index" do
    get domains_url
    assert_response :success
  end

  test "standalone fallback: should get new" do
    get new_creator_world_domain_url(@world)
    assert_response :success
  end

  test "standalone fallback: should create domain" do
    assert_difference("Domain.count", 1) do
      post creator_world_domains_url(@world), params: {
        domain: {
          hostname: "new-domain.com",
          creator_world_id: @world.id,
          node_id: @node.id,
          locale: "it",
          active: true,
          settings: '{"theme": "light"}'
        }
      }
    end
    assert_redirected_to creator_world_path(@world)
  end

  test "standalone fallback: should create domain with creator_world and no node" do
    assert_difference("Domain.count", 1) do
      post creator_world_domains_url(@world), params: {
        domain: {
          hostname: "world-only-domain.com",
          creator_world_id: @world.id,
          node_id: "",
          locale: "it",
          active: true
        }
      }
    end

    domain = Domain.order(:id).last
    assert_equal @world, domain.creator_world
    assert_nil domain.node_id
    assert_redirected_to creator_world_path(@world)
  end

  test "standalone fallback: should get edit" do
    get edit_creator_world_domain_url(@world, @domain)
    assert_response :success
    assert_select "a", text: /Apri destinazione/i
    assert_select "a[href=?]", node_path(@node)
    assert_select "a", text: /Modifica nodo/i
    assert_select "a[href=?]", edit_creator_world_node_path(@world, @node)
  end

  test "domain edit destination uses configured node even when node is not public" do
    @node.update!(status: "draft", visibility: "private")

    get edit_creator_world_domain_url(@world, @domain)

    assert_response :success
    assert_select "a", text: /Apri destinazione/i
    assert_select "a[href=?]", node_path(@node)
    assert_select "a[href=?]", edit_creator_world_node_path(@world, @node)
    assert_select "[aria-disabled=true]", count: 0
  end

  test "standalone fallback: should update domain" do
    patch creator_world_domain_url(@world, @domain), params: {
      domain: {
        hostname: "updated-host.com",
        settings: '{"theme": "dark"}'
      }
    }
    assert_redirected_to creator_world_path(@world)
    @domain.reload
    assert_equal "updated-host.com", @domain.hostname
    assert_equal "dark", @domain.settings["theme"]
  end

  test "standalone fallback: should destroy domain" do
    assert_difference("Domain.count", -1) do
      delete creator_world_domain_url(@world, @domain)
    end
    assert_redirected_to creator_world_path(@world)
  end

  test "when current_user is defined and superadmin is false, blocks CRUD" do
    ApplicationController.class_eval do
      def current_user
        Struct.new(:superadmin?).new(false)
      end
    end

    get domains_url
    assert_response :forbidden

    get new_creator_world_domain_url(@world)
    assert_response :forbidden

    post creator_world_domains_url(@world), params: { domain: { hostname: "forbidden.com" } }
    assert_response :forbidden
  ensure
    ApplicationController.class_eval do
      remove_method :current_user if method_defined?(:current_user)
    end
  end

  test "when current_user is defined and superadmin is true, allows CRUD" do
    ApplicationController.class_eval do
      def current_user
        Struct.new(:superadmin?).new(true)
      end
    end

    get domains_url
    assert_response :success
  ensure
    ApplicationController.class_eval do
      remove_method :current_user if method_defined?(:current_user)
    end
  end

  test "dynamic request host lookup: current_domain resolves via request.host" do
    get node_url(@node), headers: { "Host" => "test-domain.com" }
    assert_response :success
  end

  test "domain with creator_world and no node still scopes public show to creator_world" do
    world_only_domain = Domain.create!(
      hostname: "world-only.test",
      creator_world: @world,
      node: nil,
      active: true,
      locale: "it"
    )
    other_world = creator_worlds(:two)
    other_node = Node.create!(
      title: "Other World Root",
      slug: "other-world-root",
      creator_world: other_world,
      status: "published",
      visibility: "public"
    )

    get node_url(@node), headers: { "Host" => world_only_domain.hostname }

    assert_response :success

    get node_url(other_node), headers: { "Host" => world_only_domain.hostname }
    assert_response :not_found
  end

  test "domain with creator_world and no node still respects node visibility" do
    world_only_domain = Domain.create!(
      hostname: "world-only-private.test",
      creator_world: @world,
      node: nil,
      active: true,
      locale: "it"
    )
    @node.update!(status: "published", visibility: "private")

    get node_url(@node), headers: { "Host" => world_only_domain.hostname }

    assert_redirected_to creator_world_path(@world)
  end

  test "hidden node on domain with custom target redirects to target" do
    domain = Domain.create!(
      hostname: "custom-target.test",
      creator_world: @world,
      node: @node,
      target_controller: "creator_worlds",
      target_action: "index",
      active: true,
      locale: "it"
    )
    @node.update!(status: "draft", visibility: "public")

    get node_url(@node), headers: { "Host" => domain.hostname }

    assert_redirected_to creator_worlds_path
  end

  test "hidden child on domain with public entry node redirects to domain entry node" do
    domain = Domain.create!(
      hostname: "entry-node.test",
      creator_world: @world,
      node: @node,
      active: true,
      locale: "it"
    )
    child = nodes(:two)
    child.update!(status: "draft", visibility: "public")

    get node_url(child), headers: { "Host" => domain.hostname }

    assert_redirected_to node_path(@node)
  end

  test "hidden root on domain without node redirects to creator_world" do
    domain = Domain.create!(
      hostname: "world-fallback.test",
      creator_world: @world,
      node: nil,
      active: true,
      locale: "it"
    )
    @node.update!(status: "draft", visibility: "public")

    get node_url(@node), headers: { "Host" => domain.hostname }

    assert_redirected_to creator_world_path(@world)
  end
end
