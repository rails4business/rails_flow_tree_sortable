# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_06_08_140328) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "creator_worlds", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.text "description"
    t.string "name", null: false
    t.bigint "owner_id"
    t.string "owner_type"
    t.jsonb "settings", default: {}, null: false
    t.string "slug", null: false
    t.string "status", default: "draft", null: false
    t.datetime "updated_at", null: false
    t.index ["owner_type", "owner_id"], name: "index_creator_worlds_on_owner"
    t.index ["slug"], name: "index_creator_worlds_on_slug", unique: true
    t.index ["status"], name: "index_creator_worlds_on_status"
  end

  create_table "domains", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.string "canonical_host"
    t.datetime "created_at", null: false
    t.bigint "creator_world_id", null: false
    t.string "hostname", null: false
    t.string "locale", default: "it", null: false
    t.bigint "node_id"
    t.boolean "primary", default: false, null: false
    t.json "settings"
    t.string "target_action"
    t.string "target_controller"
    t.datetime "updated_at", null: false
    t.index ["creator_world_id"], name: "index_domains_on_creator_world_id"
    t.index ["hostname"], name: "index_domains_on_hostname", unique: true
    t.index ["node_id"], name: "index_domains_on_node_id"
  end

  create_table "node_contents", force: :cascade do |t|
    t.text "body_html"
    t.jsonb "body_json", default: {}, null: false
    t.text "body_md"
    t.datetime "created_at", null: false
    t.jsonb "data", default: {}, null: false
    t.string "editor", default: "markdown", null: false
    t.string "format", default: "markdown", null: false
    t.bigint "node_id", null: false
    t.string "source_checksum"
    t.string "source_path"
    t.datetime "updated_at", null: false
    t.index ["editor"], name: "index_node_contents_on_editor"
    t.index ["format"], name: "index_node_contents_on_format"
    t.index ["node_id"], name: "index_node_contents_on_node_id", unique: true
    t.index ["source_checksum"], name: "index_node_contents_on_source_checksum"
  end

  create_table "node_hierarchies", id: false, force: :cascade do |t|
    t.integer "ancestor_id", null: false
    t.integer "descendant_id", null: false
    t.integer "generations", null: false
    t.index ["ancestor_id", "descendant_id", "generations"], name: "node_anc_desc_idx", unique: true
    t.index ["descendant_id"], name: "node_desc_idx"
  end

  create_table "nodes", force: :cascade do |t|
    t.string "content_type"
    t.datetime "created_at", null: false
    t.bigint "creator_world_id", null: false
    t.integer "depth"
    t.text "description"
    t.bigint "link_node_id"
    t.string "node_type", default: "node", null: false
    t.bigint "parent_id"
    t.integer "position"
    t.string "slug"
    t.string "status", default: "draft", null: false
    t.string "title"
    t.datetime "updated_at", null: false
    t.string "view_type", default: "default", null: false
    t.string "visibility", default: "public", null: false
    t.index ["creator_world_id"], name: "index_nodes_on_creator_world_id"
    t.index ["link_node_id"], name: "index_nodes_on_link_node_id"
    t.index ["node_type"], name: "index_nodes_on_node_type"
    t.index ["parent_id"], name: "index_nodes_on_parent_id"
    t.index ["status"], name: "index_nodes_on_status"
    t.index ["view_type"], name: "index_nodes_on_view_type"
    t.index ["visibility"], name: "index_nodes_on_visibility"
  end

  add_foreign_key "domains", "creator_worlds"
  add_foreign_key "domains", "nodes"
  add_foreign_key "node_contents", "nodes"
  add_foreign_key "nodes", "creator_worlds"
  add_foreign_key "nodes", "nodes", column: "link_node_id"
  add_foreign_key "nodes", "nodes", column: "parent_id"
end
