class AddContentFieldsToNodes < ActiveRecord::Migration[8.1]
  def change
    add_column :nodes, :description, :text
    add_column :nodes, :node_type, :string, default: "node", null: false
    add_column :nodes, :view_type, :string, default: "default", null: false

    add_index :nodes, :node_type
    add_index :nodes, :view_type
  end
end
