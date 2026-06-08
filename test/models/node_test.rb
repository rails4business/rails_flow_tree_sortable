require "test_helper"

class NodeTest < ActiveSupport::TestCase
  test "node without parent is a root node" do
    node = Node.create!(
      title: "Root by nil parent",
      slug: "root-by-nil-parent",
      creator_world: creator_worlds(:one),
      parent: nil
    )

    assert_nil node.parent_id
    assert_includes Node.roots, node
  end
end
