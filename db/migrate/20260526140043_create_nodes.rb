class CreateNodes < ActiveRecord::Migration[8.1]
  def change
    create_table :nodes do |t|
      t.string :title
      t.string :slug
      t.string :content_type
       t.references :parent, null: true, foreign_key: { to_table: :nodes }
      t.integer :position
      t.integer :depth

      t.timestamps
    end
  end
end
