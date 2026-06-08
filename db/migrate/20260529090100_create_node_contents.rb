class CreateNodeContents < ActiveRecord::Migration[8.1]
  def change
    create_table :node_contents do |t|
      t.references :node, null: false, foreign_key: true, index: { unique: true }
      t.string :editor, null: false, default: "markdown"
      t.string :format, null: false, default: "markdown"
      t.text :body_md
      t.jsonb :body_json, null: false, default: {}
      t.text :body_html
      t.jsonb :data, null: false, default: {}
      t.string :source_path
      t.string :source_checksum

      t.timestamps
    end

    add_index :node_contents, :editor
    add_index :node_contents, :format
    add_index :node_contents, :source_checksum
  end
end
