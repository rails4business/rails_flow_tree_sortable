class CreateCreatorWorlds < ActiveRecord::Migration[8.1]
  def change
    create_table :creator_worlds do |t|
      t.references :owner, polymorphic: true, index: true
      t.boolean :active, null: false, default: true

      t.timestamps
    end
  end
end
