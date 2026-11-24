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

ActiveRecord::Schema[8.1].define(version: 2026_11_24_180000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "faq_items", force: :cascade do |t|
    t.string "question", null: false
    t.text "answer", null: false
    t.integer "position", default: 0, null: false
    t.boolean "published", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["position"], name: "index_faq_items_on_position"
  end

  create_table "lead_events", force: :cascade do |t|
    t.bigint "lead_id", null: false
    t.bigint "user_id"
    t.string "kind", null: false
    t.text "body", default: "", null: false
    t.jsonb "data", default: {}, null: false
    t.datetime "created_at", null: false
    t.index ["lead_id"], name: "index_lead_events_on_lead_id"
    t.index ["user_id"], name: "index_lead_events_on_user_id"
  end

  create_table "leads", force: :cascade do |t|
    t.integer "grade"
    t.bigint "subject_id"
    t.string "subject_name", default: "", null: false
    t.string "goal"
    t.string "lesson_format"
    t.string "name", null: false
    t.string "phone", null: false
    t.string "contact_method", default: "call", null: false
    t.string "status", default: "new", null: false
    t.bigint "teacher_id"
    t.datetime "trial_at"
    t.datetime "consent_at", null: false
    t.jsonb "utm", default: {}, null: false
    t.string "referrer", default: "", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["created_at"], name: "index_leads_on_created_at"
    t.index ["status"], name: "index_leads_on_status"
    t.index ["subject_id"], name: "index_leads_on_subject_id"
    t.index ["teacher_id"], name: "index_leads_on_teacher_id"
  end

  create_table "pages", force: :cascade do |t|
    t.string "slug", null: false
    t.string "title", null: false
    t.text "body", default: "", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["slug"], name: "index_pages_on_slug", unique: true
  end

  create_table "reviews", force: :cascade do |t|
    t.string "author_name", null: false
    t.string "author_caption", default: "", null: false
    t.text "body", null: false
    t.integer "rating", default: 5, null: false
    t.boolean "example", default: false, null: false
    t.integer "position", default: 0, null: false
    t.boolean "published", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["position"], name: "index_reviews_on_position"
  end

  create_table "sessions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "site_settings", force: :cascade do |t|
    t.string "phone", default: "", null: false
    t.string "phone_note", default: "", null: false
    t.string "telegram_url", default: "", null: false
    t.string "max_url", default: "", null: false
    t.string "vk_url", default: "", null: false
    t.string "email", default: "", null: false
    t.string "legal_name", default: "", null: false
    t.string "inn", default: "", null: false
    t.string "ogrn", default: "", null: false
    t.integer "price_individual", default: 1500, null: false
    t.integer "price_group", default: 1500, null: false
    t.boolean "price_from", default: true, null: false
    t.string "lesson_duration", default: "", null: false
    t.string "group_size", default: "", null: false
    t.jsonb "price_included", default: [], null: false
    t.jsonb "price_rows", default: [], null: false
    t.text "price_note", default: "", null: false
    t.string "hero_eyebrow", default: "", null: false
    t.string "hero_title", default: "", null: false
    t.text "hero_lead", default: "", null: false
    t.string "picker_title", default: "", null: false
    t.string "platforms", default: "", null: false
    t.jsonb "credentials", default: [], null: false
    t.jsonb "goals", default: [], null: false
    t.jsonb "steps", default: [], null: false
    t.jsonb "benefits", default: [], null: false
    t.string "signup_title", default: "", null: false
    t.text "signup_text", default: "", null: false
    t.jsonb "signup_steps", default: [], null: false
    t.text "footer_text", default: "", null: false
    t.string "seo_title", default: "", null: false
    t.text "seo_description", default: "", null: false
    t.string "yandex_metrika_id", default: "", null: false
    t.text "telegram_bot_token"
    t.string "telegram_chat_ids", default: "", null: false
    t.string "notify_emails", default: "", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "(true)", name: "index_site_settings_singleton", unique: true
  end

  create_table "subjects", force: :cascade do |t|
    t.string "key", null: false
    t.string "name", null: false
    t.string "tab_label", default: "", null: false
    t.string "accusative", default: "", null: false
    t.string "school_note", default: "", null: false
    t.jsonb "topics", default: [], null: false
    t.integer "position", default: 0, null: false
    t.boolean "published", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["key"], name: "index_subjects_on_key", unique: true
    t.index ["position"], name: "index_subjects_on_position"
  end

  create_table "teacher_subjects", force: :cascade do |t|
    t.bigint "teacher_id", null: false
    t.bigint "subject_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["subject_id"], name: "index_teacher_subjects_on_subject_id"
    t.index ["teacher_id", "subject_id"], name: "index_teacher_subjects_on_teacher_id_and_subject_id", unique: true
    t.index ["teacher_id"], name: "index_teacher_subjects_on_teacher_id"
  end

  create_table "teachers", force: :cascade do |t|
    t.string "name", null: false
    t.string "short_name", default: "", null: false
    t.string "initials", default: "", null: false
    t.jsonb "highlights", default: [], null: false
    t.string "details_label", default: "Все дипломы и образование", null: false
    t.jsonb "details", default: [], null: false
    t.integer "position", default: 0, null: false
    t.boolean "published", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["position"], name: "index_teachers_on_position"
  end

  create_table "users", force: :cascade do |t|
    t.string "email_address", null: false
    t.string "password_digest", null: false
    t.string "name", default: "", null: false
    t.string "role", default: "manager", null: false
    t.boolean "active", default: true, null: false
    t.datetime "last_sign_in_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "lead_events", "leads", on_delete: :cascade
  add_foreign_key "lead_events", "users", on_delete: :nullify
  add_foreign_key "leads", "subjects", on_delete: :nullify
  add_foreign_key "leads", "teachers", on_delete: :nullify
  add_foreign_key "sessions", "users", on_delete: :cascade
  add_foreign_key "teacher_subjects", "subjects", on_delete: :cascade
  add_foreign_key "teacher_subjects", "teachers", on_delete: :cascade
end
