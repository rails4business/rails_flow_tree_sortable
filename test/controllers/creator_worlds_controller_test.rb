require "test_helper"

class CreatorWorldsControllerTest < ActionDispatch::IntegrationTest
  setup do
    Node.rebuild!
    @world = creator_worlds(:one)
  end

  test "standalone fallback: should get index" do
    get creator_worlds_url
    assert_response :success
    assert_select "h1", text: /Creator/i
    assert_select "span", text: /Domini/i
    assert_select "a[href=?]", creator_world_path(@world)
    assert_select "a", text: "Apri", count: 0
    assert_select "a", text: /Modifica/i, count: 0
    assert_select "a", text: /Nuovo CreatorWorld/i, count: 0
  end

  test "creator_world index is public for normal users" do
    ApplicationController.class_eval do
      def current_user
        Struct.new(:superadmin?).new(false)
      end
    end

    get creator_worlds_url
    assert_response :success
    assert_select "h1", text: /Creator/i
  ensure
    ApplicationController.class_eval do
      remove_method :current_user if method_defined?(:current_user)
    end
  end

  test "standalone fallback: should show creator_world directly without redirecting" do
    get creator_world_url(@world)
    assert_response :success
    assert_select "h1", text: @world.display_name
    assert_select "h2", text: /Domini collegati/i
  end

  test "creator_world show renders domains as public url cards" do
    Domain.create!(
      hostname: "portfolio.example.test",
      creator_world: @world,
      target_controller: "creator_worlds",
      target_action: "index",
      active: true
    )

    get creator_world_url(@world)

    assert_response :success
    assert_select "a[href=?]", creator_worlds_path
    assert_select "th", text: /Stato/i, count: 0
    assert_select "th", text: /Primario/i, count: 0
    assert_select "th", text: /Entry point/i, count: 0
  end

  test "creator_world show domain card falls back to public node path" do
    node = nodes(:one)
    node.update!(status: "published", visibility: "public")
    Domain.create!(
      hostname: "node-card.example.test",
      creator_world: @world,
      node: node,
      active: true
    )

    get creator_world_url(@world)

    assert_response :success
    assert_select "a[href=?]", node_path(node)
  end

  test "creator_world show domain card prefers target over associated public node" do
    node = nodes(:one)
    node.update!(status: "published", visibility: "public")
    Domain.create!(
      hostname: "node-target-card.example.test",
      creator_world: @world,
      node: node,
      target_controller: "creator_worlds",
      target_action: "index",
      active: true
    )

    get creator_world_url(@world)

    assert_response :success
    assert_select "a[href=?]", creator_worlds_path
  end

  test "creator_world show domain card falls back to creator_world portfolio" do
    Domain.create!(
      hostname: "root-card.example.test",
      creator_world: @world,
      active: true
    )

    get creator_world_url(@world)

    assert_response :success
    assert_select "a[href=?]", creator_world_path(@world)
  end

  test "creator_world show domain card falls back to portfolio when no public node exists" do
    nodes(:one).update!(status: "draft", visibility: "public")
    Domain.create!(
      hostname: "blocked-card.example.test",
      creator_world: @world,
      active: true
    )

    get creator_world_url(@world)

    assert_response :success
    assert_match "blocked-card.example.test", response.body
    assert_select "a[href=?]", creator_world_path(@world)
    assert_select "a[href=?]", node_path(nodes(:one)), count: 0
  end

  test "creator_world show is public for normal users" do
    ApplicationController.class_eval do
      def current_user
        Struct.new(:superadmin?).new(false)
      end
    end

    get creator_world_url(@world)
    assert_response :success
    assert_select "h1", text: @world.display_name
  ensure
    ApplicationController.class_eval do
      remove_method :current_user if method_defined?(:current_user)
    end
  end

  test "standalone fallback: should get profile settings and domains list" do
    get profile_creator_world_url(@world)
    assert_response :success
    assert_select "h1", text: /Albero/i
    assert_select "h3", text: /Dettagli CreatorWorld/i
    assert_select "h2", text: /Domini collegati/i
  end

  test "owned creator_world profile rejects anonymous access" do
    @world.update!(owner_type: "DummyProfile", owner_id: 10)

    get profile_creator_world_url(@world)

    assert_response :forbidden
  end

  test "owned creator_world profile allows owner" do
    @world.update!(owner_type: "DummyProfile", owner_id: 10)

    get profile_creator_world_url(@world), headers: { "X-Test-Profile-Id" => "10" }

    assert_response :success
  end

  test "owned creator_world profile allows superadmin" do
    @world.update!(owner_type: "DummyProfile", owner_id: 10)

    get profile_creator_world_url(@world), headers: { "X-Test-Superadmin" => "true" }

    assert_response :success
  end

  test "standalone fallback: should get new" do
    get new_creator_world_url
    assert_response :success
  end

  test "standalone fallback: should create creator_world" do
    assert_difference("CreatorWorld.count", 1) do
      post creator_worlds_url, params: {
        creator_world: {
          name: "New World",
          slug: "new-world",
          status: "published",
          active: true
        }
      }
    end
    assert_redirected_to creator_world_nodes_path(CreatorWorld.last)
  end

  test "standalone fallback: should get edit" do
    get edit_creator_world_url(@world)
    assert_response :success
  end

  test "standalone fallback: should update creator_world" do
    patch creator_world_url(@world), params: {
      creator_world: {
        name: "Updated Name"
      }
    }
    assert_redirected_to creator_world_nodes_path(@world)
    @world.reload
    assert_equal "Updated Name", @world.name
  end
end
