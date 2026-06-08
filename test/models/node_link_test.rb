require "test_helper"

class NodeLinkTest < ActiveSupport::TestCase
  setup do
    @world = creator_worlds(:one)
    @node_a = nodes(:one)
    @node_b = nodes(:two)
  end

  test "should allow setting a valid link_node" do
    node_c = Node.new(
      title: "Bridge Node",
      slug: "bridge-node",
      creator_world: @world,
      link_node: @node_a
    )
    assert node_c.valid?
  end

  test "cannot set link_node to self" do
    node = Node.create!(
      title: "Self Linker",
      slug: "self-linker",
      creator_world: @world
    )
    node.link_node = node
    assert_not node.valid?
    assert_includes node.errors[:link_node_id], "non può essere il nodo stesso"
  end

  test "cannot set link_node from a different creator world" do
    other_world = CreatorWorld.create!(name: "Other World", slug: "other-world")
    other_node = Node.create!(
      title: "Other World Node",
      slug: "other-world-node",
      creator_world: other_world
    )

    node = Node.new(
      title: "Bridge to other world",
      slug: "bridge-to-other-world",
      creator_world: @world,
      link_node: other_node
    )
    assert_not node.valid?
    assert_includes node.errors[:link_node_id], "deve appartenere allo stesso CreatorWorld"
  end

  test "cannot set link_node if the node already has children" do
    # @node_a has @node_b as a child in fixtures
    assert @node_a.children.any?
    @node_a.link_node = @node_b
    assert_not @node_a.valid?
    assert_includes @node_a.errors[:link_node_id], "non può essere impostato per un nodo che ha già dei figli"
  end

  test "cannot add a child to a bridge node" do
    bridge = Node.create!(
      title: "Bridge Node",
      slug: "bridge-node",
      creator_world: @world,
      link_node: @node_a
    )
    assert bridge.bridge_node?

    child = Node.new(
      title: "Child of Bridge",
      slug: "child-of-bridge",
      creator_world: @world,
      parent: bridge
    )
    assert_not child.valid?
    assert_includes child.errors[:parent_id], "non può essere un nodo ponte (i nodi ponte non possono avere figli)"
  end

  test "detects circular loops" do
    node_c = Node.create!(
      title: "Node C",
      slug: "node-c",
      creator_world: @world
    )
    # We create a chain: C -> B -> C
    # First, link C to B
    node_c.link_node = @node_b
    assert node_c.valid?
    node_c.save!

    # Now make B a bridge node to C (B doesn't have children once we remove it from A? Oh, wait, A is parent of B in fixture. B has no children in fixtures though)
    # Let's check: B has no children
    assert_empty @node_b.children

    @node_b.link_node = node_c
    assert_not @node_b.valid?
    assert_includes @node_b.errors[:link_node_id], "crea un ciclo/loop infinito di collegamenti"
  end

  test "resolves target correctly" do
    # Create C -> B -> A
    node_c = Node.create!(
      title: "Node C",
      slug: "node-c",
      creator_world: @world,
      link_node: @node_b
    )
    @node_b.update!(link_node: @node_a)

    assert_equal @node_a, node_c.resolve_target
    assert_equal @node_a, @node_b.resolve_target
    assert_equal @node_a, @node_a.resolve_target
  end
end
