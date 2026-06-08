class HardenCreatorWorldsAndNodes < ActiveRecord::Migration[8.1]
  class MigrationCreatorWorld < ActiveRecord::Base
    self.table_name = "creator_worlds"
  end

  class MigrationNode < ActiveRecord::Base
    self.table_name = "nodes"
  end

  def up
    add_column :creator_worlds, :name, :string
    add_column :creator_worlds, :slug, :string
    add_column :creator_worlds, :description, :text
    add_column :creator_worlds, :status, :string, null: false, default: "draft"
    add_column :creator_worlds, :settings, :jsonb, null: false, default: {}

    MigrationCreatorWorld.reset_column_information
    MigrationNode.reset_column_information

    MigrationCreatorWorld.find_each do |creator_world|
      owner_label = [creator_world.owner_type, creator_world.owner_id].compact_blank.join(" #")
      fallback_name = owner_label.presence || "CreatorWorld #{creator_world.id}"

      creator_world.update_columns(
        name: creator_world.name.presence || fallback_name,
        slug: creator_world.slug.presence || "creator-world-#{creator_world.id}"
      )
    end

    orphan_nodes = MigrationNode.where(creator_world_id: nil)
    if orphan_nodes.exists?
      legacy_creator_world = MigrationCreatorWorld.find_or_create_by!(slug: "legacy-creator-world") do |creator_world|
        creator_world.name = "Legacy CreatorWorld"
        creator_world.status = "draft"
        creator_world.active = true
        creator_world.settings = {}
      end

      orphan_nodes.update_all(
        creator_world_id: legacy_creator_world.id,
        updated_at: Time.current
      )
    end

    change_column_null :creator_worlds, :name, false
    change_column_null :creator_worlds, :slug, false
    change_column_null :nodes, :creator_world_id, false

    add_index :creator_worlds, :slug, unique: true
    add_index :creator_worlds, :status
  end

  def down
    remove_index :creator_worlds, :status
    remove_index :creator_worlds, :slug

    change_column_null :nodes, :creator_world_id, true

    remove_column :creator_worlds, :settings
    remove_column :creator_worlds, :status
    remove_column :creator_worlds, :description
    remove_column :creator_worlds, :slug
    remove_column :creator_worlds, :name
  end
end
