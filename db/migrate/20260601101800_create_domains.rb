class CreateDomains < ActiveRecord::Migration[8.1]
  def change
    create_table :domains do |t|
      t.boolean :active, default: true, null: false
      t.string :canonical_host
      t.string :hostname, null: false
      t.string :locale, default: "it", null: false
      t.boolean :primary, default: false, null: false
      t.json :settings
      t.string :target_action
      t.string :target_controller

      # Link to engine models
      t.references :creator_world, foreign_key: true, null: false
      t.references :node, foreign_key: true, null: true

      t.timestamps
    end

    add_index :domains, :hostname, unique: true
  end
end
