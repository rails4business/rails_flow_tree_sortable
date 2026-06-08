class AddPublicationFieldsToNodes < ActiveRecord::Migration[8.1]
  class MigrationNode < ActiveRecord::Base
    self.table_name = "nodes"
  end

  def up
    add_column :nodes, :status, :string, null: false, default: "draft"
    add_column :nodes, :visibility, :string, null: false, default: "public"

    MigrationNode.reset_column_information
    MigrationNode.update_all(status: "published", visibility: "public")

    add_index :nodes, :status
    add_index :nodes, :visibility
  end

  def down
    remove_index :nodes, :visibility
    remove_index :nodes, :status
    remove_column :nodes, :visibility
    remove_column :nodes, :status
  end
end
