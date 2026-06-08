class AddLinkNodeIdToNodes < ActiveRecord::Migration[8.1]
  def change
    add_reference :nodes, :link_node, null: true, foreign_key: { to_table: :nodes }
  end
end

