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

ActiveRecord::Schema[8.1].define(version: 2026_05_27_000012) do
  create_table "accounts", id: :string, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.string "slug", null: false
    t.datetime "updated_at", null: false
    t.index ["slug"], name: "index_accounts_on_slug", unique: true
  end

  create_table "comments", id: :string, force: :cascade do |t|
    t.string "author_id", null: false
    t.text "body", null: false
    t.datetime "created_at", null: false
    t.string "post_id", null: false
    t.datetime "updated_at", null: false
    t.index ["author_id"], name: "index_comments_on_author_id"
    t.index ["post_id", "created_at"], name: "index_comments_on_post_id_and_created_at"
    t.index ["post_id"], name: "index_comments_on_post_id"
  end

  create_table "identities", id: :string, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "email_address", null: false
    t.datetime "updated_at", null: false
    t.index ["email_address"], name: "index_identities_on_email_address", unique: true
  end

  create_table "magic_links", id: :string, force: :cascade do |t|
    t.string "code", null: false
    t.datetime "created_at", null: false
    t.datetime "expires_at", null: false
    t.string "identity_id", null: false
    t.integer "purpose", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["code"], name: "index_magic_links_on_code", unique: true
    t.index ["expires_at"], name: "index_magic_links_on_expires_at"
    t.index ["identity_id"], name: "index_magic_links_on_identity_id"
  end

  create_table "post_archivals", id: :string, force: :cascade do |t|
    t.string "archiver_id", null: false
    t.datetime "created_at", null: false
    t.string "post_id", null: false
    t.datetime "updated_at", null: false
    t.index ["archiver_id"], name: "index_post_archivals_on_archiver_id"
    t.index ["post_id"], name: "index_post_archivals_on_post_id", unique: true
  end

  create_table "post_featurings", id: :string, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "curator_id", null: false
    t.string "post_id", null: false
    t.text "reason"
    t.datetime "updated_at", null: false
    t.index ["curator_id"], name: "index_post_featurings_on_curator_id"
    t.index ["post_id"], name: "index_post_featurings_on_post_id", unique: true
  end

  create_table "post_publications", id: :string, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "post_id", null: false
    t.datetime "published_at", null: false
    t.string "publisher_id", null: false
    t.datetime "updated_at", null: false
    t.index ["post_id"], name: "index_post_publications_on_post_id", unique: true
    t.index ["publisher_id"], name: "index_post_publications_on_publisher_id"
  end

  create_table "posts", id: :string, force: :cascade do |t|
    t.string "account_id", null: false
    t.string "author_id", null: false
    t.text "body", default: "", null: false
    t.datetime "created_at", null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "created_at"], name: "index_posts_on_account_id_and_created_at"
    t.index ["account_id"], name: "index_posts_on_account_id"
    t.index ["author_id"], name: "index_posts_on_author_id"
  end

  create_table "sessions", id: :string, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "identity_id", null: false
    t.string "ip_address"
    t.datetime "updated_at", null: false
    t.string "user_agent"
    t.index ["identity_id"], name: "index_sessions_on_identity_id"
  end

  create_table "users", id: :string, force: :cascade do |t|
    t.string "account_id", null: false
    t.datetime "created_at", null: false
    t.string "identity_id", null: false
    t.string "name", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_users_on_account_id"
    t.index ["identity_id", "account_id"], name: "index_users_on_identity_id_and_account_id", unique: true
    t.index ["identity_id"], name: "index_users_on_identity_id"
  end

  create_table "webhook_deliveries", id: :string, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "delivered_at"
    t.text "error_message"
    t.string "event_type", null: false
    t.json "payload", null: false
    t.integer "response_code"
    t.integer "status", default: 0, null: false
    t.datetime "updated_at", null: false
    t.string "webhook_id", null: false
    t.index ["webhook_id"], name: "index_webhook_deliveries_on_webhook_id"
  end

  create_table "webhooks", id: :string, force: :cascade do |t|
    t.string "account_id", null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.string "event_types", default: "", null: false
    t.string "secret", null: false
    t.datetime "updated_at", null: false
    t.string "url", null: false
    t.index ["account_id"], name: "index_webhooks_on_account_id"
  end

  add_foreign_key "comments", "posts"
  add_foreign_key "comments", "users", column: "author_id"
  add_foreign_key "magic_links", "identities"
  add_foreign_key "post_archivals", "posts"
  add_foreign_key "post_archivals", "users", column: "archiver_id"
  add_foreign_key "post_featurings", "posts"
  add_foreign_key "post_featurings", "users", column: "curator_id"
  add_foreign_key "post_publications", "posts"
  add_foreign_key "post_publications", "users", column: "publisher_id"
  add_foreign_key "posts", "accounts"
  add_foreign_key "posts", "users", column: "author_id"
  add_foreign_key "sessions", "identities"
  add_foreign_key "users", "accounts"
  add_foreign_key "users", "identities"
  add_foreign_key "webhook_deliveries", "webhooks"
  add_foreign_key "webhooks", "accounts"
end
