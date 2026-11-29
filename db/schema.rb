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

ActiveRecord::Schema[8.1].define(version: 2026_11_29_120000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"
  enable_extension "pg_trgm"

  create_table "active_admin_comments", force: :cascade do |t|
    t.bigint "author_id"
    t.string "author_type"
    t.text "body"
    t.datetime "created_at", null: false
    t.string "namespace"
    t.bigint "resource_id"
    t.string "resource_type"
    t.datetime "updated_at", null: false
    t.index ["author_type", "author_id"], name: "index_active_admin_comments_on_author"
    t.index ["namespace"], name: "index_active_admin_comments_on_namespace"
    t.index ["resource_type", "resource_id"], name: "index_active_admin_comments_on_resource"
  end

  create_table "active_storage_attachments", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.bigint "record_id", null: false
    t.string "record_type", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.string "content_type"
    t.datetime "created_at", null: false
    t.string "filename", null: false
    t.string "key", null: false
    t.text "metadata"
    t.string "service_name", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "admin_users", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "current_sign_in_at"
    t.string "current_sign_in_ip"
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.datetime "last_sign_in_at"
    t.string "last_sign_in_ip"
    t.datetime "remember_created_at"
    t.integer "sign_in_count", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_admin_users_on_email", unique: true
  end

  create_table "arcane_shots", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "created_by_id"
    t.text "description", default: "", null: false
    t.integer "level", default: 1, null: false
    t.string "original_title"
    t.datetime "published_at"
    t.string "searchable_title", default: "", null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.bigint "updated_by_id"
    t.index ["created_by_id"], name: "index_arcane_shots_on_created_by_id"
    t.index ["updated_by_id"], name: "index_arcane_shots_on_updated_by_id"
  end

  create_table "bastions", force: :cascade do |t|
    t.string "category", null: false
    t.datetime "created_at", null: false
    t.bigint "created_by_id"
    t.text "description", default: "", null: false
    t.integer "level", default: 0, null: false
    t.text "original_description", default: "", null: false
    t.string "original_title"
    t.datetime "published_at"
    t.string "searchable_title", default: "", null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.bigint "updated_by_id"
    t.index ["created_by_id"], name: "index_bastions_on_created_by_id"
    t.index ["updated_by_id"], name: "index_bastions_on_updated_by_id"
  end

  create_table "bot_commands", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.jsonb "data", default: {}, null: false
    t.text "description"
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.index ["title"], name: "index_bot_commands_on_title", unique: true
  end

  create_table "character_klass_abilities", force: :cascade do |t|
    t.bigint "character_klass_id", null: false
    t.datetime "created_at", null: false
    t.bigint "created_by_id"
    t.text "description", default: "", null: false
    t.integer "levels", default: [], null: false, array: true
    t.string "original_title"
    t.datetime "published_at"
    t.string "searchable_title", default: "", null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.bigint "updated_by_id"
    t.index ["character_klass_id"], name: "index_character_klass_abilities_on_character_klass_id"
    t.index ["created_by_id"], name: "index_character_klass_abilities_on_created_by_id"
    t.index ["updated_by_id"], name: "index_character_klass_abilities_on_updated_by_id"
  end

  create_table "character_klasses", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "created_by_id"
    t.text "description", default: "", null: false
    t.string "original_title"
    t.bigint "parent_klass_id"
    t.datetime "published_at"
    t.string "searchable_title", default: "", null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.bigint "updated_by_id"
    t.index ["created_by_id"], name: "index_character_klasses_on_created_by_id"
    t.index ["parent_klass_id"], name: "index_character_klasses_on_parent_klass_id"
    t.index ["updated_by_id"], name: "index_character_klasses_on_updated_by_id"
  end

  create_table "characteristics", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "created_by_id"
    t.text "description", default: "", null: false
    t.string "original_title"
    t.datetime "published_at"
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.bigint "updated_by_id"
    t.index ["created_by_id"], name: "index_characteristics_on_created_by_id"
    t.index ["updated_by_id"], name: "index_characteristics_on_updated_by_id"
  end

  create_table "common_files", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
  end

  create_table "creatures", force: :cascade do |t|
    t.integer "armor_class", default: 0, null: false
    t.float "challenge_rating", default: 0.0, null: false
    t.datetime "created_at", null: false
    t.bigint "created_by_id"
    t.string "creature_size", default: "unknown", null: false
    t.string "creature_subtype"
    t.string "creature_type", default: "unknown", null: false
    t.string "description", null: false
    t.integer "description_size", default: 0, null: false
    t.string "edition_source", default: "MM25", null: false
    t.integer "hit_points", default: 0, null: false
    t.string "hit_points_formula"
    t.string "import_source", default: "phb24_manual_transfer", null: false
    t.string "original_description", default: "", null: false
    t.integer "original_description_size", default: 0, null: false
    t.string "original_title"
    t.datetime "published_at"
    t.bigint "responsible_id"
    t.string "searchable_title", default: "", null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.bigint "updated_by_id"
    t.index ["created_by_id"], name: "index_creatures_on_created_by_id"
    t.index ["published_at"], name: "index_creatures_on_published_at", where: "(published_at IS NOT NULL)"
    t.index ["responsible_id"], name: "index_creatures_on_responsible_id"
    t.index ["title"], name: "index_creatures_on_title"
    t.index ["title"], name: "index_creatures_on_title_gin", opclass: :gin_trgm_ops, using: :gin
    t.index ["updated_by_id"], name: "index_creatures_on_updated_by_id"
  end

  create_table "equipment_items", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "created_by_id"
    t.text "description", default: "", null: false
    t.string "item_type", null: false, comment: "enum"
    t.string "original_title"
    t.string "price"
    t.datetime "published_at"
    t.string "searchable_title", default: "", null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.bigint "updated_by_id"
    t.string "weight"
    t.index ["created_by_id"], name: "index_equipment_items_on_created_by_id"
    t.index ["updated_by_id"], name: "index_equipment_items_on_updated_by_id"
  end

  create_table "favorites", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "favoritable_id", null: false
    t.string "favoritable_type", null: false
    t.bigint "telegram_user_id", null: false
    t.datetime "updated_at", null: false
    t.index ["favoritable_type", "favoritable_id"], name: "index_favorites_on_favoritable"
    t.index ["telegram_user_id", "favoritable_type", "favoritable_id"], name: "index_favorites_uniqueness", unique: true
    t.index ["telegram_user_id"], name: "index_favorites_on_telegram_user_id"
  end

  create_table "feat_groups", force: :cascade do |t|
    t.string "title", null: false
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["title"], name: "index_feat_groups_on_title", unique: true
  end

  create_table "feat_types", force: :cascade do |t|
    t.string "title", null: false
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["title"], name: "index_feat_types_on_title", unique: true
  end

  create_table "feats", force: :cascade do |t|
    t.string "category", null: false
    t.datetime "created_at", null: false
    t.bigint "created_by_id"
    t.text "description", default: "", null: false
    t.string "original_title"
    t.datetime "published_at"
    t.string "searchable_title", default: "", null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.bigint "updated_by_id"
    t.bigint "feat_type_id", null: false
    t.bigint "source_id"
    t.bigint "feat_group_id"
    t.integer "min_level"
    t.string "requirement_kinds", default: [], null: false, array: true
    t.index ["created_by_id"], name: "index_feats_on_created_by_id"
    t.index ["feat_group_id"], name: "index_feats_on_feat_group_id"
    t.index ["feat_type_id"], name: "index_feats_on_feat_type_id"
    t.index ["source_id"], name: "index_feats_on_source_id"
    t.index ["updated_by_id"], name: "index_feats_on_updated_by_id"
    t.check_constraint "min_level >= 1 AND min_level <= 20", name: "feats_min_level_range"
  end

  create_table "feedbacks", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "external_user_id"
    t.text "message", null: false
    t.jsonb "payload", default: {}, null: false
    t.datetime "updated_at", null: false
    t.index ["external_user_id"], name: "index_feedbacks_on_external_user_id"
  end

  create_table "glossary_categories", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "original_title"
    t.bigint "parent_category_id"
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.index ["parent_category_id"], name: "index_glossary_categories_on_parent_category_id"
  end

  create_table "glossary_items", force: :cascade do |t|
    t.bigint "category_id", null: false
    t.datetime "created_at", null: false
    t.bigint "created_by_id"
    t.text "description", default: "", null: false
    t.string "original_title"
    t.datetime "published_at"
    t.string "searchable_title", default: "", null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.bigint "updated_by_id"
    t.index ["category_id"], name: "index_glossary_items_on_category_id"
    t.index ["created_by_id"], name: "index_glossary_items_on_created_by_id"
    t.index ["updated_by_id"], name: "index_glossary_items_on_updated_by_id"
  end

  create_table "invocations", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "created_by_id"
    t.text "description", default: "", null: false
    t.integer "level", default: 1, null: false
    t.string "original_title"
    t.datetime "published_at"
    t.string "searchable_title", default: "", null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.bigint "updated_by_id"
    t.index ["created_by_id"], name: "index_invocations_on_created_by_id"
    t.index ["updated_by_id"], name: "index_invocations_on_updated_by_id"
  end

  create_table "magic_items", force: :cascade do |t|
    t.string "attunement", default: "unrequired", null: false
    t.string "category", default: "other", null: false
    t.boolean "charges", default: false, null: false
    t.datetime "created_at", null: false
    t.bigint "created_by_id"
    t.boolean "cursed", default: false, null: false
    t.text "description", default: "", null: false
    t.string "original_title", default: "", null: false
    t.string "price", default: "", null: false
    t.datetime "published_at"
    t.string "rarity", default: "common", null: false
    t.string "searchable_title", default: "", null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.bigint "updated_by_id"
    t.index ["created_by_id"], name: "index_magic_items_on_created_by_id"
    t.index ["updated_by_id"], name: "index_magic_items_on_updated_by_id"
  end

  create_table "maneuvers", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "created_by_id"
    t.text "description", default: "", null: false
    t.string "original_title"
    t.datetime "published_at"
    t.string "searchable_title", default: "", null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.bigint "updated_by_id"
    t.index ["created_by_id"], name: "index_maneuvers_on_created_by_id"
    t.index ["updated_by_id"], name: "index_maneuvers_on_updated_by_id"
  end

  create_table "mentions", force: :cascade do |t|
    t.bigint "another_mentionable_id"
    t.string "another_mentionable_type"
    t.datetime "created_at", null: false
    t.bigint "mentionable_id"
    t.string "mentionable_type"
    t.datetime "updated_at", null: false
    t.index ["another_mentionable_type", "another_mentionable_id"], name: "index_mentions_on_another_mentionable"
    t.index ["mentionable_id", "mentionable_type", "another_mentionable_type", "another_mentionable_id"], name: "index_mentions_on_mentionable", unique: true
  end

  create_table "message_deliveries", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.text "error_message"
    t.string "error_reason"
    t.bigint "external_id", null: false
    t.bigint "message_distribution_id", null: false
    t.bigint "recipient_id", null: false
    t.string "recipient_type", null: false
    t.datetime "sent_at"
    t.string "status", default: "pending", null: false
    t.datetime "updated_at", null: false
    t.index ["message_distribution_id", "recipient_type", "recipient_id"], name: "index_message_deliveries_on_distribution_and_recipient", unique: true
    t.index ["message_distribution_id", "status"], name: "index_message_deliveries_on_message_distribution_id_and_status"
    t.index ["message_distribution_id"], name: "index_message_deliveries_on_message_distribution_id"
    t.index ["recipient_type", "recipient_id"], name: "index_message_deliveries_on_recipient"
  end

  create_table "message_distributions", force: :cascade do |t|
    t.datetime "active_since"
    t.text "content", null: false
    t.datetime "created_at", null: false
    t.bigint "created_by_id"
    t.integer "delivered_count", default: 0, null: false
    t.integer "failed_count", default: 0, null: false
    t.datetime "finished_at"
    t.integer "min_command_count"
    t.boolean "only_active", default: true, null: false
    t.integer "recipients_count", default: 0, null: false
    t.boolean "send_to_chats", default: false, null: false
    t.boolean "send_to_users", default: true, null: false
    t.datetime "started_at"
    t.string "status", default: "draft", null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.bigint "updated_by_id"
    t.index ["created_by_id"], name: "index_message_distributions_on_created_by_id"
    t.index ["updated_by_id"], name: "index_message_distributions_on_updated_by_id"
  end

  create_table "metamagics", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "created_by_id"
    t.text "description", default: "", null: false
    t.string "original_title"
    t.datetime "published_at"
    t.string "searchable_title", default: "", null: false
    t.integer "sorcery_points", default: 1, null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.bigint "updated_by_id"
    t.index ["created_by_id"], name: "index_metamagics_on_created_by_id"
    t.index ["updated_by_id"], name: "index_metamagics_on_updated_by_id"
  end

  create_table "origins", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "created_by_id"
    t.text "description", default: "", null: false
    t.string "edition_source", default: "MM25", null: false
    t.string "original_title"
    t.datetime "published_at"
    t.string "searchable_title", default: "", null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.bigint "updated_by_id"
    t.index ["created_by_id"], name: "index_origins_on_created_by_id"
    t.index ["updated_by_id"], name: "index_origins_on_updated_by_id"
  end

  create_table "pg_search_documents", force: :cascade do |t|
    t.text "content"
    t.datetime "created_at", null: false
    t.boolean "published", default: false, null: false
    t.bigint "searchable_id"
    t.string "searchable_type"
    t.datetime "updated_at", null: false
    t.index ["published"], name: "index_pg_search_documents_on_published"
    t.index ["searchable_type", "searchable_id"], name: "index_pg_search_documents_on_searchable"
  end

  create_table "plans", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "created_by_id"
    t.text "description", default: "", null: false
    t.integer "level", default: 1, null: false
    t.string "original_title"
    t.datetime "published_at"
    t.string "searchable_title", default: "", null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.bigint "updated_by_id"
    t.index ["created_by_id"], name: "index_plans_on_created_by_id"
    t.index ["updated_by_id"], name: "index_plans_on_updated_by_id"
  end

  create_table "psionic_powers", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "created_by_id"
    t.text "description", default: "", null: false
    t.integer "level", default: 1, null: false
    t.string "original_title"
    t.datetime "published_at"
    t.string "searchable_title", default: "", null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.bigint "updated_by_id"
    t.index ["created_by_id"], name: "index_psionic_powers_on_created_by_id"
    t.index ["updated_by_id"], name: "index_psionic_powers_on_updated_by_id"
  end

  create_table "races", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "created_by_id"
    t.text "description", default: "", null: false
    t.string "original_title"
    t.datetime "published_at"
    t.string "searchable_title", default: "", null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.bigint "updated_by_id"
    t.index ["created_by_id"], name: "index_races_on_created_by_id"
    t.index ["updated_by_id"], name: "index_races_on_updated_by_id"
  end

  create_table "segments", force: :cascade do |t|
    t.bigint "attribute_resource_id"
    t.string "attribute_resource_type"
    t.datetime "created_at", null: false
    t.bigint "resource_id"
    t.string "resource_type"
    t.datetime "updated_at", null: false
    t.index ["attribute_resource_type", "attribute_resource_id"], name: "index_segments_on_attribute_resource"
    t.index ["resource_id", "resource_type", "attribute_resource_type", "attribute_resource_id"], name: "index_segments_on_resource", unique: true
  end

  create_table "sources", force: :cascade do |t|
    t.string "title", null: false
    t.string "code", null: false
    t.string "icon"
    t.text "books"
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["code"], name: "index_sources_on_code", unique: true
    t.index ["icon"], name: "index_sources_on_icon", unique: true, where: "(icon IS NOT NULL)"
    t.index ["title"], name: "index_sources_on_title", unique: true
  end

  create_table "spells", force: :cascade do |t|
    t.string "casting_time", default: "action", null: false
    t.boolean "concentration", default: false
    t.datetime "created_at", null: false
    t.bigint "created_by_id"
    t.string "description", null: false
    t.integer "level", default: 0, null: false
    t.string "original_title"
    t.datetime "published_at"
    t.integer "requested_count", default: 0, null: false
    t.bigint "responsible_id"
    t.boolean "ritual", default: false
    t.string "school", comment: "enum"
    t.string "searchable_title", default: "", null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.bigint "updated_by_id"
    t.index ["created_by_id"], name: "index_spells_on_created_by_id"
    t.index ["published_at"], name: "index_spells_on_published_at", where: "(published_at IS NOT NULL)"
    t.index ["responsible_id"], name: "index_spells_on_responsible_id"
    t.index ["title"], name: "index_spells_on_title"
    t.index ["title"], name: "index_spells_on_title_gin", opclass: :gin_trgm_ops, using: :gin
    t.index ["updated_by_id"], name: "index_spells_on_updated_by_id"
  end

  create_table "spells_character_klasses", force: :cascade do |t|
    t.bigint "character_klass_id", null: false
    t.datetime "created_at", null: false
    t.bigint "spell_id", null: false
    t.datetime "updated_at", null: false
    t.index ["character_klass_id"], name: "index_spells_character_klasses_on_character_klass_id"
    t.index ["spell_id", "character_klass_id"], name: "idx_on_spell_id_character_klass_id_549ccbeb87", unique: true
    t.index ["spell_id"], name: "index_spells_character_klasses_on_spell_id"
  end

  create_table "telegram_chats", force: :cascade do |t|
    t.datetime "bot_added_at"
    t.datetime "bot_removed_at"
    t.integer "command_requested_count", default: 0, null: false
    t.datetime "created_at", null: false
    t.bigint "external_id", null: false
    t.datetime "last_seen_at"
    t.datetime "updated_at", null: false
    t.index ["external_id"], name: "index_telegram_chats_on_external_id", unique: true
  end

  create_table "telegram_users", force: :cascade do |t|
    t.boolean "admin", default: false, null: false
    t.datetime "bot_removed_at"
    t.bigint "chat_id"
    t.integer "command_requested_count", default: 0, null: false
    t.datetime "created_at", null: false
    t.bigint "external_id", null: false
    t.datetime "last_seen_at"
    t.string "unselected_search_categories", default: [], null: false, array: true
    t.datetime "updated_at", null: false
    t.string "username"
    t.index ["chat_id"], name: "index_telegram_users_on_chat_id"
    t.index ["external_id"], name: "index_telegram_users_on_external_id", unique: true
    t.index ["last_seen_at"], name: "index_telegram_users_on_last_seen_at"
  end

  create_table "tools", force: :cascade do |t|
    t.string "category", default: "other", null: false
    t.datetime "created_at", null: false
    t.bigint "created_by_id"
    t.text "description", default: "", null: false
    t.string "original_title"
    t.datetime "published_at"
    t.string "searchable_title", default: "", null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.bigint "updated_by_id"
    t.index ["created_by_id"], name: "index_tools_on_created_by_id"
    t.index ["updated_by_id"], name: "index_tools_on_updated_by_id"
  end

  create_table "wild_magics", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "created_by_id"
    t.text "description", null: false
    t.int4range "roll", null: false
    t.datetime "updated_at", null: false
    t.bigint "updated_by_id"
    t.index ["created_by_id"], name: "index_wild_magics_on_created_by_id"
    t.index ["roll"], name: "index_wild_magics_on_roll", unique: true
    t.index ["updated_by_id"], name: "index_wild_magics_on_updated_by_id"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "arcane_shots", "admin_users", column: "created_by_id"
  add_foreign_key "arcane_shots", "admin_users", column: "updated_by_id"
  add_foreign_key "bastions", "admin_users", column: "created_by_id"
  add_foreign_key "bastions", "admin_users", column: "updated_by_id"
  add_foreign_key "character_klass_abilities", "admin_users", column: "created_by_id"
  add_foreign_key "character_klass_abilities", "admin_users", column: "updated_by_id"
  add_foreign_key "character_klass_abilities", "character_klasses"
  add_foreign_key "character_klasses", "admin_users", column: "created_by_id"
  add_foreign_key "character_klasses", "admin_users", column: "updated_by_id"
  add_foreign_key "character_klasses", "character_klasses", column: "parent_klass_id"
  add_foreign_key "characteristics", "admin_users", column: "created_by_id"
  add_foreign_key "characteristics", "admin_users", column: "updated_by_id"
  add_foreign_key "creatures", "admin_users", column: "created_by_id"
  add_foreign_key "creatures", "admin_users", column: "responsible_id"
  add_foreign_key "creatures", "admin_users", column: "updated_by_id"
  add_foreign_key "equipment_items", "admin_users", column: "created_by_id"
  add_foreign_key "equipment_items", "admin_users", column: "updated_by_id"
  add_foreign_key "favorites", "telegram_users"
  add_foreign_key "feats", "admin_users", column: "created_by_id"
  add_foreign_key "feats", "admin_users", column: "updated_by_id"
  add_foreign_key "feats", "feat_groups"
  add_foreign_key "feats", "feat_types"
  add_foreign_key "feats", "sources"
  add_foreign_key "glossary_categories", "glossary_categories", column: "parent_category_id"
  add_foreign_key "glossary_items", "admin_users", column: "created_by_id"
  add_foreign_key "glossary_items", "admin_users", column: "updated_by_id"
  add_foreign_key "glossary_items", "glossary_categories", column: "category_id"
  add_foreign_key "invocations", "admin_users", column: "created_by_id"
  add_foreign_key "invocations", "admin_users", column: "updated_by_id"
  add_foreign_key "magic_items", "admin_users", column: "created_by_id"
  add_foreign_key "magic_items", "admin_users", column: "updated_by_id"
  add_foreign_key "maneuvers", "admin_users", column: "created_by_id"
  add_foreign_key "maneuvers", "admin_users", column: "updated_by_id"
  add_foreign_key "message_deliveries", "message_distributions"
  add_foreign_key "message_distributions", "admin_users", column: "created_by_id"
  add_foreign_key "message_distributions", "admin_users", column: "updated_by_id"
  add_foreign_key "metamagics", "admin_users", column: "created_by_id"
  add_foreign_key "metamagics", "admin_users", column: "updated_by_id"
  add_foreign_key "origins", "admin_users", column: "created_by_id"
  add_foreign_key "origins", "admin_users", column: "updated_by_id"
  add_foreign_key "plans", "admin_users", column: "created_by_id"
  add_foreign_key "plans", "admin_users", column: "updated_by_id"
  add_foreign_key "psionic_powers", "admin_users", column: "created_by_id"
  add_foreign_key "psionic_powers", "admin_users", column: "updated_by_id"
  add_foreign_key "races", "admin_users", column: "created_by_id"
  add_foreign_key "races", "admin_users", column: "updated_by_id"
  add_foreign_key "spells", "admin_users", column: "created_by_id"
  add_foreign_key "spells", "admin_users", column: "responsible_id"
  add_foreign_key "spells", "admin_users", column: "updated_by_id"
  add_foreign_key "spells_character_klasses", "character_klasses"
  add_foreign_key "spells_character_klasses", "spells"
  add_foreign_key "tools", "admin_users", column: "created_by_id"
  add_foreign_key "tools", "admin_users", column: "updated_by_id"
  add_foreign_key "wild_magics", "admin_users", column: "created_by_id"
  add_foreign_key "wild_magics", "admin_users", column: "updated_by_id"
end
