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

ActiveRecord::Schema[7.1].define(version: 2026_12_31_120000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_stat_statements"
  enable_extension "plpgsql"

  create_table "action_plans", force: :cascade do |t|
    t.string "name"
    t.text "description"
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "sector"
    t.boolean "public", default: true, null: false
    t.boolean "checklist_tracking_visible", default: true, null: false
    t.datetime "archived_at"
    t.index ["archived_at"], name: "index_action_plans_on_archived_at"
    t.index ["user_id"], name: "index_action_plans_on_user_id"
  end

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

  create_table "ai_action_requests", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "ai_conversation_id", null: false
    t.bigint "ai_message_id"
    t.string "kind", null: false
    t.string "status", default: "pending", null: false
    t.string "confirmation_token", null: false
    t.jsonb "payload", default: {}, null: false
    t.jsonb "preview", default: {}, null: false
    t.jsonb "result", default: {}, null: false
    t.datetime "expires_at", null: false
    t.datetime "executed_at"
    t.datetime "cancelled_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["ai_conversation_id", "status"], name: "index_ai_action_requests_on_ai_conversation_id_and_status"
    t.index ["ai_conversation_id"], name: "index_ai_action_requests_on_ai_conversation_id"
    t.index ["ai_message_id"], name: "index_ai_action_requests_on_ai_message_id"
    t.index ["user_id"], name: "index_ai_action_requests_on_user_id"
    t.check_constraint "kind::text = ANY (ARRAY['create_task'::character varying, 'create_plan'::character varying, 'update_task'::character varying, 'create_automation'::character varying, 'create_employee'::character varying]::text[])", name: "ai_action_requests_valid_kind"
    t.check_constraint "status::text = ANY (ARRAY['pending'::character varying::text, 'executed'::character varying::text, 'cancelled'::character varying::text])", name: "ai_action_requests_valid_status"
  end

  create_table "ai_api_requests", force: :cascade do |t|
    t.string "model", null: false
    t.string "feature", null: false
    t.string "credential_fingerprint", null: false
    t.datetime "requested_at", null: false
    t.integer "http_status"
    t.integer "duration_ms", null: false
    t.bigint "input_tokens"
    t.bigint "output_tokens"
    t.bigint "total_tokens"
    t.datetime "retry_at"
    t.bigint "user_id"
    t.string "collaborator_type"
    t.bigint "collaborator_id"
    t.index ["collaborator_type", "collaborator_id"], name: "index_ai_api_requests_on_collaborator"
    t.index ["credential_fingerprint", "requested_at"], name: "index_ai_api_requests_on_credential_and_time"
    t.index ["model", "requested_at"], name: "index_ai_api_requests_on_model_and_requested_at"
    t.index ["user_id"], name: "index_ai_api_requests_on_user_id"
    t.check_constraint "collaborator_type IS NULL AND collaborator_id IS NULL OR collaborator_type IS NOT NULL AND (collaborator_type::text = ANY (ARRAY['Employee'::character varying::text, 'Driver'::character varying::text, 'Operator'::character varying::text, 'Ajudante'::character varying::text, 'AzAjudante'::character varying::text])) AND collaborator_id IS NOT NULL AND user_id IS NULL", name: "ai_api_requests_valid_collaborator"
  end

  create_table "ai_conversations", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "request_token"
    t.datetime "requested_at"
    t.text "error_message"
    t.datetime "usage_window_at"
    t.integer "usage_count", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.jsonb "automation_setup", default: {}, null: false
    t.index ["user_id"], name: "index_ai_conversations_on_user_id", unique: true
  end

  create_table "ai_messages", force: :cascade do |t|
    t.bigint "ai_conversation_id", null: false
    t.string "role", null: false
    t.text "content", null: false
    t.jsonb "sources", default: [], null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.jsonb "page_context", default: {}, null: false
    t.index ["ai_conversation_id", "id"], name: "index_ai_messages_on_ai_conversation_id_and_id"
    t.index ["ai_conversation_id"], name: "index_ai_messages_on_ai_conversation_id"
    t.check_constraint "role::text = ANY (ARRAY['user'::character varying::text, 'assistant'::character varying::text])", name: "ai_messages_valid_role"
  end

  create_table "ai_settings", force: :cascade do |t|
    t.string "primary_model", default: "gemini-3.6-flash", null: false
    t.integer "meeting_audio_max_minutes", default: 15, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.jsonb "model_limits", default: {}, null: false
    t.datetime "usage_tracking_started_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "user_usage_tracking_started_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "collaborator_usage_tracking_started_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
  end

  create_table "ajudantes", force: :cascade do |t|
    t.string "matricula"
    t.string "promax"
    t.string "nome"
    t.string "cpf"
    t.date "data_nascimento"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "active", default: true, null: false
    t.date "retired_at"
    t.bigint "employee_id"
    t.index ["active"], name: "index_ajudantes_on_active"
    t.index ["employee_id"], name: "index_ajudantes_on_employee_id"
  end

  create_table "android_releases", force: :cascade do |t|
    t.string "channel", default: "release", null: false
    t.integer "version_code", null: false
    t.string "version_name", null: false
    t.text "notes"
    t.string "sha256", null: false
    t.bigint "byte_size", null: false
    t.boolean "published", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["channel", "version_code"], name: "index_android_releases_on_channel_and_version_code", unique: true
    t.check_constraint "version_code > 0 AND byte_size > 0", name: "android_releases_positive_values"
  end

  create_table "automation_rules", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "name", null: false
    t.text "description"
    t.string "source_key", null: false
    t.string "operation", default: "count", null: false
    t.string "period", default: "today", null: false
    t.jsonb "filters", default: {}, null: false
    t.string "condition_operator", default: "always", null: false
    t.decimal "condition_value", precision: 18, scale: 4
    t.string "action_key", null: false
    t.jsonb "action_config", default: {}, null: false
    t.string "schedule", default: "manual", null: false
    t.integer "execution_hour", default: 8, null: false
    t.integer "weekday", default: 1, null: false
    t.integer "month_day", default: 1, null: false
    t.boolean "enabled", default: false, null: false
    t.datetime "next_run_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "replicated_from_rule_id"
    t.bigint "replicated_for_plan_id"
    t.index "((action_config ->> 'routine_template_id'::text)), ((action_config ->> 'routine_indicator_id'::text))", name: "idx_enabled_automation_indicator", unique: true, where: "((enabled = true) AND ((action_key)::text = 'update_indicator'::text))"
    t.index ["next_run_at"], name: "index_automation_rules_on_next_run_at", where: "(enabled = true)"
    t.index ["replicated_for_plan_id", "replicated_from_rule_id"], name: "idx_automation_replicas_on_plan_and_source", unique: true
    t.index ["replicated_from_rule_id"], name: "index_automation_rules_on_replicated_from_rule_id"
    t.index ["user_id"], name: "index_automation_rules_on_user_id"
  end

  create_table "automation_runs", force: :cascade do |t|
    t.bigint "automation_rule_id", null: false
    t.bigint "actor_id"
    t.string "trigger", null: false
    t.string "status", null: false
    t.string "message", null: false
    t.string "effect_key"
    t.jsonb "details", default: {}, null: false
    t.datetime "created_at", null: false
    t.index ["actor_id"], name: "index_automation_runs_on_actor_id"
    t.index ["automation_rule_id", "created_at"], name: "index_automation_runs_on_automation_rule_id_and_created_at"
    t.index ["automation_rule_id", "effect_key"], name: "idx_unique_automation_effect", unique: true, where: "(effect_key IS NOT NULL)"
    t.index ["automation_rule_id"], name: "index_automation_runs_on_automation_rule_id"
    t.check_constraint "status::text = ANY (ARRAY['success'::character varying::text, 'unchanged'::character varying::text, 'skipped'::character varying::text, 'failed'::character varying::text])", name: "automation_runs_valid_status"
  end

  create_table "autonomies", force: :cascade do |t|
    t.string "registration"
    t.string "equipment_type"
    t.string "service_type"
    t.string "plate"
    t.text "report"
    t.string "evidence"
    t.string "user_type"
    t.integer "user_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "az_ajudantes", force: :cascade do |t|
    t.string "matricula"
    t.string "nome"
    t.string "cpf"
    t.date "data_nascimento"
    t.integer "turno"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "active", default: true, null: false
    t.date "retired_at"
    t.bigint "employee_id"
    t.index ["active"], name: "index_az_ajudantes_on_active"
    t.index ["employee_id"], name: "index_az_ajudantes_on_employee_id"
  end

  create_table "az_mapas", force: :cascade do |t|
    t.date "data"
    t.integer "turno", default: [], array: true
    t.integer "tipo"
    t.float "resultado"
    t.boolean "atingiu_meta", default: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "az_rv_imports", force: :cascade do |t|
    t.string "source_type", null: false
    t.date "reference_date"
    t.string "original_filename", null: false
    t.string "file_digest", null: false
    t.string "status", default: "completed", null: false
    t.integer "rows_imported", default: 0, null: false
    t.integer "rows_skipped", default: 0, null: false
    t.text "error_message"
    t.bigint "user_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["source_type", "file_digest"], name: "index_az_rv_imports_on_source_type_and_file_digest", unique: true
    t.index ["user_id"], name: "index_az_rv_imports_on_user_id"
  end

  create_table "az_rv_on_demand_activities", force: :cascade do |t|
    t.bigint "az_rv_import_id", null: false
    t.string "source_key", null: false
    t.string "warehouse"
    t.string "activity"
    t.string "activity_code"
    t.string "address"
    t.string "task_number"
    t.string "employee_name", null: false
    t.string "employee_key", null: false
    t.datetime "created_at_source"
    t.datetime "associated_at"
    t.datetime "finalized_at"
    t.string "validation_status"
    t.string "task_status"
    t.text "observation"
    t.string "plate"
    t.string "vehicle_type"
    t.string "transport_type"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "employee_id"
    t.index ["az_rv_import_id"], name: "index_az_rv_on_demand_activities_on_az_rv_import_id"
    t.index ["employee_id"], name: "index_az_rv_on_demand_activities_on_employee_id"
    t.index ["employee_key", "created_at_source"], name: "index_az_rv_ondemand_on_employee_and_date"
    t.index ["source_key"], name: "index_az_rv_on_demand_activities_on_source_key", unique: true
  end

  create_table "az_rv_points", force: :cascade do |t|
    t.bigint "az_rv_import_id", null: false
    t.string "employee_name", null: false
    t.string "employee_key", null: false
    t.date "reference_date", null: false
    t.decimal "credits", precision: 16, scale: 2, default: "0.0", null: false
    t.decimal "debits", precision: 16, scale: 2, default: "0.0", null: false
    t.decimal "total_points", precision: 16, scale: 2, default: "0.0", null: false
    t.decimal "reported_value", precision: 16, scale: 2, default: "0.0", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "employee_id"
    t.index ["az_rv_import_id"], name: "index_az_rv_points_on_az_rv_import_id"
    t.index ["employee_id"], name: "index_az_rv_points_on_employee_id"
    t.index ["employee_key", "reference_date"], name: "index_az_rv_points_on_employee_key_and_reference_date", unique: true
  end

  create_table "az_rv_tasks", force: :cascade do |t|
    t.bigint "az_rv_import_id", null: false
    t.string "source_key", null: false
    t.string "warehouse"
    t.string "map_code"
    t.string "task_number"
    t.string "horse_plate"
    t.string "trailer_plate"
    t.string "origin"
    t.string "destination"
    t.string "pallet"
    t.string "priority"
    t.string "status"
    t.string "task_type"
    t.string "employee_name", null: false
    t.string "employee_key", null: false
    t.datetime "created_at_source"
    t.datetime "associated_at"
    t.datetime "changed_at"
    t.datetime "released_at"
    t.string "completed_task"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "employee_id"
    t.index ["az_rv_import_id"], name: "index_az_rv_tasks_on_az_rv_import_id"
    t.index ["employee_id"], name: "index_az_rv_tasks_on_employee_id"
    t.index ["employee_key", "created_at_source"], name: "index_az_rv_tasks_on_employee_key_and_created_at_source"
    t.index ["source_key"], name: "index_az_rv_tasks_on_source_key", unique: true
  end

  create_table "buckets", force: :cascade do |t|
    t.string "name"
    t.integer "position"
    t.bigint "action_plan_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "inbox", default: false, null: false
    t.bigint "user_id"
    t.index ["action_plan_id"], name: "index_buckets_on_action_plan_id"
    t.index ["user_id"], name: "index_buckets_on_personal_inbox_owner", unique: true, where: "(inbox = true)"
    t.index ["user_id"], name: "index_buckets_on_user_id"
    t.check_constraint "inbox = true AND user_id IS NOT NULL AND action_plan_id IS NULL OR inbox = false AND user_id IS NULL AND action_plan_id IS NOT NULL", name: "buckets_owner_matches_inbox"
  end

  create_table "budget_categories", force: :cascade do |t|
    t.string "name"
    t.string "sector"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "calculation_rate_versions", force: :cascade do |t|
    t.string "categoria", null: false
    t.string "nome", null: false
    t.decimal "valor", precision: 16, scale: 6, null: false
    t.date "effective_on"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["categoria", "nome", "effective_on"], name: "index_calculation_rate_versions_lookup"
  end

  create_table "checklist_defects", force: :cascade do |t|
    t.bigint "checklist_id", null: false
    t.text "description"
    t.string "location"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["checklist_id"], name: "index_checklist_defects_on_checklist_id"
  end

  create_table "checklist_items", force: :cascade do |t|
    t.bigint "checklist_template_id", null: false
    t.string "description"
    t.integer "position"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["checklist_template_id"], name: "index_checklist_items_on_checklist_template_id"
  end

  create_table "checklist_occurrences", force: :cascade do |t|
    t.bigint "task_id", null: false
    t.bigint "employee_id"
    t.bigint "recorded_by_id", null: false
    t.date "occurred_on", null: false
    t.string "checklist_kind", null: false
    t.text "notes"
    t.datetime "cancelled_at"
    t.bigint "cancelled_by_id"
    t.text "cancellation_reason"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "exclusion_category"
    t.string "spot_plate"
    t.index ["cancelled_by_id"], name: "index_checklist_occurrences_on_cancelled_by_id"
    t.index ["employee_id", "occurred_on", "checklist_kind"], name: "index_justified_checklist_occurrences", where: "(exclusion_category IS NOT NULL)"
    t.index ["employee_id"], name: "index_checklist_occurrences_on_employee_id"
    t.index ["occurred_on", "employee_id"], name: "index_checklist_occurrences_on_occurred_on_and_employee_id"
    t.index ["recorded_by_id"], name: "index_checklist_occurrences_on_recorded_by_id"
    t.index ["spot_plate", "occurred_on"], name: "index_checklist_occurrences_on_spot_plate_and_occurred_on"
    t.index ["task_id", "employee_id", "occurred_on", "checklist_kind"], name: "index_active_checklist_occurrences", unique: true, where: "(cancelled_at IS NULL)"
    t.index ["task_id", "spot_plate", "occurred_on", "checklist_kind"], name: "index_active_spot_checklist_occurrences", unique: true, where: "((cancelled_at IS NULL) AND (spot_plate IS NOT NULL))"
    t.index ["task_id"], name: "index_checklist_occurrences_on_task_id"
    t.check_constraint "employee_id IS NOT NULL AND spot_plate IS NULL OR employee_id IS NULL AND spot_plate IS NOT NULL", name: "checklist_occurrence_exactly_one_subject"
  end

  create_table "checklist_photos", force: :cascade do |t|
    t.bigint "checklist_id", null: false
    t.string "kind"
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["checklist_id"], name: "index_checklist_photos_on_checklist_id"
  end

  create_table "checklist_responses", force: :cascade do |t|
    t.bigint "checklist_id", null: false
    t.bigint "checklist_item_id", null: false
    t.string "status"
    t.text "comment"
    t.string "photo"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["checklist_id"], name: "index_checklist_responses_on_checklist_id"
    t.index ["checklist_item_id"], name: "index_checklist_responses_on_checklist_item_id"
  end

  create_table "checklist_templates", force: :cascade do |t|
    t.string "name"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "plate_required"
    t.string "setor"
    t.boolean "kilometer_required"
    t.boolean "gas_state_required"
    t.boolean "vehicle_model_required"
    t.boolean "responsavel_required"
    t.boolean "origin_required"
    t.boolean "photos_required"
    t.boolean "photo_only", default: false
    t.boolean "five_s_az"
  end

  create_table "checklists", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "checklist_template_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "plate_id"
    t.string "placa_manual"
    t.string "responsavel"
    t.string "vehicle_model"
    t.string "gas_state"
    t.float "kilometer"
    t.string "origin"
    t.string "status", default: "draft"
    t.text "observation"
    t.index ["checklist_template_id"], name: "index_checklists_on_checklist_template_id"
    t.index ["plate_id"], name: "index_checklists_on_plate_id"
    t.index ["user_id"], name: "index_checklists_on_user_id"
  end

  create_table "color_themes", force: :cascade do |t|
    t.string "key", null: false
    t.string "name", null: false
    t.string "description"
    t.string "base_color", null: false
    t.string "primary_color", null: false
    t.string "accent_color", null: false
    t.string "highlight_color", null: false
    t.string "decoration"
    t.boolean "promotion_enabled", default: false, null: false
    t.string "promotion_text"
    t.date "promotion_starts_on"
    t.date "promotion_ends_on"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "preserve_original_palette", default: false, null: false
    t.string "extra_color"
    t.jsonb "header_decoration", default: {}, null: false
    t.index ["key"], name: "index_color_themes_on_key", unique: true
  end

  create_table "comments", force: :cascade do |t|
    t.text "content"
    t.bigint "task_id", null: false
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["task_id"], name: "index_comments_on_task_id"
    t.index ["user_id"], name: "index_comments_on_user_id"
  end

  create_table "cost_centers", force: :cascade do |t|
    t.string "name"
    t.string "sector"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "daily_summaries", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.date "summary_date", null: false
    t.integer "status", default: 0, null: false
    t.text "content"
    t.jsonb "sources", default: [], null: false
    t.integer "attempts", default: 0, null: false
    t.datetime "next_attempt_at", null: false
    t.datetime "processing_started_at"
    t.string "processing_token"
    t.string "last_error"
    t.datetime "delivered_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "summary_date"], name: "index_daily_summaries_on_user_id_and_summary_date", unique: true
    t.index ["user_id"], name: "index_daily_summaries_on_user_id"
  end

  create_table "downloads", force: :cascade do |t|
    t.string "title"
    t.string "description"
    t.string "category"
    t.string "file_type"
    t.string "file_size"
    t.string "url"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "sector"
  end

  create_table "drivers", force: :cascade do |t|
    t.string "matricula"
    t.string "promax"
    t.string "nome"
    t.string "cpf"
    t.date "data_nascimento"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "autonomy", default: false, null: false
    t.boolean "active", default: true, null: false
    t.date "retired_at"
    t.bigint "employee_id"
    t.index ["active"], name: "index_drivers_on_active"
    t.index ["employee_id"], name: "index_drivers_on_employee_id"
  end

  create_table "employee_career_events", force: :cascade do |t|
    t.bigint "employee_id", null: false
    t.bigint "user_id", null: false
    t.jsonb "details", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["employee_id"], name: "index_employee_career_events_on_employee_id"
    t.index ["user_id"], name: "index_employee_career_events_on_user_id"
  end

  create_table "employee_names", force: :cascade do |t|
    t.bigint "employee_id", null: false
    t.string "name", null: false
    t.string "normalized_name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["employee_id", "normalized_name"], name: "index_employee_names_on_employee_id_and_normalized_name", unique: true
    t.index ["employee_id"], name: "index_employee_names_on_employee_id"
    t.index ["normalized_name"], name: "index_employee_names_on_normalized_name"
  end

  create_table "employee_roles", force: :cascade do |t|
    t.bigint "employee_id", null: false
    t.string "cargo", null: false
    t.string "promax"
    t.date "starts_on"
    t.date "ends_on"
    t.boolean "legacy", default: false, null: false
    t.text "reason", null: false
    t.bigint "created_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "sector", default: "du", null: false
    t.integer "turno"
    t.boolean "pending_start", default: false, null: false
    t.index ["created_by_id"], name: "index_employee_roles_on_created_by_id"
    t.index ["employee_id"], name: "index_employee_roles_on_employee_id"
    t.index ["promax", "cargo"], name: "index_employee_roles_on_promax_and_cargo"
    t.index ["sector", "cargo", "starts_on", "ends_on"], name: "index_employee_roles_profile_period"
    t.check_constraint "pending_start = false OR starts_on IS NULL AND ends_on IS NULL AND legacy = false", name: "employee_role_pending_start_dates"
    t.check_constraint "sector::text = 'du'::text AND (cargo::text = ANY (ARRAY['motorista'::character varying, 'van'::character varying, 'ajudante'::character varying]::text[])) AND (promax IS NOT NULL OR pending_start = true OR legacy = true) OR sector::text = 'az'::text AND (cargo::text = ANY (ARRAY['operador'::character varying, 'ajudante'::character varying]::text[])) AND (turno IS NOT NULL AND turno >= 0 AND turno <= 2 OR (legacy = true OR pending_start = true) AND turno IS NULL)", name: "employee_role_valid_profile"
    t.check_constraint "starts_on IS NOT NULL OR legacy = true OR pending_start = true", name: "employee_role_start_required"
    t.check_constraint "starts_on IS NULL OR ends_on IS NULL OR ends_on >= starts_on", name: "employee_role_valid_dates"
  end

  create_table "employees", force: :cascade do |t|
    t.string "nome", null: false
    t.string "matricula"
    t.string "cpf"
    t.date "data_nascimento"
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.date "retired_at"
    t.jsonb "registration_aliases", default: [], null: false
    t.date "registered_on"
    t.boolean "historical_only", default: false, null: false
    t.index ["matricula"], name: "index_employees_on_matricula"
    t.index ["registration_aliases"], name: "index_employees_on_registration_aliases", using: :gin
    t.check_constraint "historical_only AND NOT active OR NOT historical_only AND matricula IS NOT NULL", name: "employees_historical_identity"
  end

  create_table "fleet_availabilities", force: :cascade do |t|
    t.date "date", null: false
    t.integer "agreed_quantity", default: 0, null: false
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.json "special_routes", default: {}, null: false
    t.datetime "locked_at"
    t.bigint "locked_by_id"
    t.datetime "auto_lock_exempted_at"
    t.index ["date"], name: "idx_fleet_availability_date", unique: true
    t.index ["locked_by_id"], name: "index_fleet_availabilities_on_locked_by_id"
  end

  create_table "fleet_availability_changes", force: :cascade do |t|
    t.bigint "fleet_availability_item_id", null: false
    t.bigint "user_id", null: false
    t.integer "from_status"
    t.integer "to_status"
    t.string "reason"
    t.text "observation"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "supplier_id"
    t.index ["fleet_availability_item_id"], name: "index_fleet_availability_changes_on_fleet_availability_item_id"
    t.index ["supplier_id"], name: "index_fleet_availability_changes_on_supplier_id"
    t.index ["user_id"], name: "index_fleet_availability_changes_on_user_id"
  end

  create_table "fleet_availability_email_settings", force: :cascade do |t|
    t.boolean "enabled", default: true, null: false
    t.text "recipients", default: "", null: false
    t.text "cc", default: "", null: false
    t.text "bcc", default: "", null: false
    t.string "subject", default: "Disponibilidade da frota - %{date}", null: false
    t.text "body", default: "Segue em anexo a disponibilidade da frota do dia %{date}.", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "fleet_availability_items", force: :cascade do |t|
    t.bigint "fleet_availability_id", null: false
    t.bigint "plate_id", null: false
    t.integer "status", default: 0, null: false
    t.integer "position", default: 0, null: false
    t.string "reason"
    t.text "observation"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "special_route"
    t.bigint "supplier_id"
    t.index ["fleet_availability_id", "plate_id"], name: "idx_fleet_availability_item", unique: true
    t.index ["fleet_availability_id", "position"], name: "index_fleet_availability_items_on_unique_available_position", unique: true, where: "(status = 0)"
    t.index ["fleet_availability_id"], name: "index_fleet_availability_items_on_fleet_availability_id"
    t.index ["plate_id"], name: "index_fleet_availability_items_on_plate_id"
    t.index ["supplier_id"], name: "index_fleet_availability_items_on_supplier_id"
  end

  create_table "fleet_availability_settings", force: :cascade do |t|
    t.string "auto_lock_time", default: "08:00", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "auto_open_time", default: "08:00", null: false
  end

  create_table "fleet_dimensioning_standard_plates", force: :cascade do |t|
    t.bigint "fleet_dimensioning_id", null: false
    t.bigint "plate_id", null: false
    t.integer "position"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "special_route"
    t.index ["fleet_dimensioning_id", "plate_id"], name: "idx_fleet_dimensioning_standard_plate_plate", unique: true
    t.index ["fleet_dimensioning_id", "position"], name: "idx_dimensioning_standard_plate_position", unique: true, where: "(special_route IS NULL)"
    t.index ["fleet_dimensioning_id", "special_route"], name: "idx_dimensioning_standard_plate_route", unique: true, where: "(special_route IS NOT NULL)"
    t.index ["fleet_dimensioning_id"], name: "idx_on_fleet_dimensioning_id_02907e8fbc"
    t.index ["plate_id"], name: "index_fleet_dimensioning_standard_plates_on_plate_id"
  end

  create_table "fleet_dimensionings", force: :cascade do |t|
    t.string "label", null: false
    t.date "start_date", null: false
    t.date "end_date", null: false
    t.integer "route_quantity", default: 0, null: false
    t.integer "van_quantity", default: 0, null: false
    t.integer "vespertina_quantity", default: 0, null: false
    t.integer "as_quantity", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["label"], name: "index_fleet_dimensionings_on_label", unique: true
    t.index ["start_date", "end_date"], name: "index_fleet_dimensionings_on_start_date_and_end_date"
  end

  create_table "fuel_consumptions", force: :cascade do |t|
    t.string "driver_name"
    t.decimal "km_per_liter"
    t.decimal "km_per_liter_goal"
    t.decimal "impact"
    t.decimal "total_value"
    t.integer "refuelings_count"
    t.decimal "liters"
    t.decimal "km_driven"
    t.decimal "co2_impact"
    t.string "period"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "gasola_supplies", force: :cascade do |t|
    t.string "external_id", null: false
    t.string "registration"
    t.string "plate"
    t.string "fuel"
    t.string "category"
    t.string "status"
    t.datetime "concluded_at", null: false
    t.decimal "liters", precision: 16, scale: 6
    t.decimal "distance", precision: 16, scale: 6
    t.decimal "goal", precision: 16, scale: 6
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.decimal "co2_emission", precision: 20, scale: 6
    t.decimal "co2_goal", precision: 20, scale: 6
    t.decimal "co2_impact", precision: 20, scale: 6
    t.index ["external_id"], name: "index_gasola_supplies_on_external_id", unique: true
    t.index ["registration", "concluded_at"], name: "index_gasola_supplies_on_registration_and_concluded_at"
  end

  create_table "gasola_sync_runs", force: :cascade do |t|
    t.datetime "from_at", null: false
    t.datetime "to_at", null: false
    t.integer "records_count", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "hidden_action_plans", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "action_plan_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["action_plan_id"], name: "index_hidden_action_plans_on_action_plan_id"
    t.index ["user_id", "action_plan_id"], name: "index_hidden_action_plans_on_user_id_and_action_plan_id", unique: true
    t.index ["user_id"], name: "index_hidden_action_plans_on_user_id"
  end

  create_table "invoice_email_import_settings", force: :cascade do |t|
    t.string "sender_email", default: "postoparadao1@gmail.com", null: false
    t.string "imap_folder", default: "INBOX", null: false
    t.string "schedule_time", default: "07:00", null: false
    t.bigint "purchaser_id"
    t.bigint "budget_category_id"
    t.bigint "fallback_cost_center_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["budget_category_id"], name: "index_invoice_email_import_settings_on_budget_category_id"
    t.index ["fallback_cost_center_id"], name: "index_invoice_email_import_settings_on_fallback_cost_center_id"
    t.index ["purchaser_id"], name: "index_invoice_email_import_settings_on_purchaser_id"
  end

  create_table "invoice_email_imports", force: :cascade do |t|
    t.string "message_id", null: false
    t.string "sender", null: false
    t.string "subject"
    t.datetime "received_at"
    t.string "status", default: "processed", null: false
    t.text "error_message"
    t.bigint "invoice_id"
    t.datetime "processed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["message_id"], name: "index_invoice_email_imports_on_message_id", unique: true
    t.index ["status"], name: "index_invoice_email_imports_on_status"
  end

  create_table "invoice_goal_categories", force: :cascade do |t|
    t.bigint "invoice_goal_id", null: false
    t.bigint "budget_category_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["budget_category_id"], name: "index_invoice_goal_categories_on_budget_category_id"
    t.index ["invoice_goal_id", "budget_category_id"], name: "index_invoice_goal_categories_on_goal_and_category", unique: true
    t.index ["invoice_goal_id"], name: "index_invoice_goal_categories_on_invoice_goal_id"
  end

  create_table "invoice_goals", force: :cascade do |t|
    t.string "name", null: false
    t.string "sector", null: false
    t.date "reference_month", null: false
    t.decimal "target_amount", precision: 15, scale: 2, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.date "ends_at"
    t.index ["sector", "reference_month", "name"], name: "index_invoice_goals_on_sector_and_reference_month_and_name", unique: true
  end

  create_table "invoice_numbers", force: :cascade do |t|
    t.string "number"
    t.bigint "invoice_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "cost_center_id"
    t.decimal "amount", precision: 15, scale: 2, default: "0.0", null: false
    t.index ["cost_center_id"], name: "index_invoice_numbers_on_cost_center_id"
    t.index ["invoice_id"], name: "index_invoice_numbers_on_invoice_id"
  end

  create_table "invoices", force: :cascade do |t|
    t.bigint "supplier_id", null: false
    t.string "number"
    t.date "date"
    t.decimal "total"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "code"
    t.date "date_issued"
    t.date "due_date"
    t.integer "cost_center"
    t.text "document_urls", default: [], array: true
    t.bigint "purchaser_id"
    t.bigint "budget_category_id"
    t.bigint "created_by_id"
    t.index ["budget_category_id"], name: "index_invoices_on_budget_category_id"
    t.index ["code"], name: "index_invoices_on_code", unique: true
    t.index ["created_by_id"], name: "index_invoices_on_created_by_id"
    t.index ["purchaser_id"], name: "index_invoices_on_purchaser_id"
    t.index ["supplier_id"], name: "index_invoices_on_supplier_id"
  end

  create_table "labels", force: :cascade do |t|
    t.string "name"
    t.string "color"
    t.bigint "action_plan_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["action_plan_id"], name: "index_labels_on_action_plan_id"
  end

  create_table "mapa_cargo_overrides", force: :cascade do |t|
    t.bigint "mapa_id", null: false
    t.bigint "user_id", null: false
    t.string "previous_cargo"
    t.string "cargo"
    t.text "reason", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["mapa_id"], name: "index_mapa_cargo_overrides_on_mapa_id"
    t.index ["user_id"], name: "index_mapa_cargo_overrides_on_user_id"
    t.check_constraint "cargo IS NULL OR (cargo::text = ANY (ARRAY['motorista'::character varying::text, 'van'::character varying::text, 'ajudante'::character varying::text]))", name: "mapa_override_valid_cargo"
    t.check_constraint "previous_cargo IS NULL OR (previous_cargo::text = ANY (ARRAY['motorista'::character varying::text, 'van'::character varying::text, 'ajudante'::character varying::text]))", name: "mapa_override_valid_previous_cargo"
  end

  create_table "mapas", force: :cascade do |t|
    t.string "mapa"
    t.string "data"
    t.string "matric_motorista"
    t.float "fator"
    t.float "cx_total"
    t.float "cx_real"
    t.float "pdv_total"
    t.float "pdv_real"
    t.string "recarga"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "matric_ajudante"
    t.string "matric_ajudante_2"
    t.string "plate"
    t.string "cargo_override"
    t.text "cargo_override_reason"
    t.datetime "cargo_override_at"
    t.bigint "cargo_override_user_id"
    t.string "entrega", default: "Rota", null: false
    t.index ["cargo_override_user_id"], name: "index_mapas_on_cargo_override_user_id"
    t.index ["created_at", "id"], name: "index_mapas_on_created_at_and_id"
    t.index ["data"], name: "index_mapas_on_data"
    t.index ["mapa"], name: "index_mapas_on_mapa"
    t.index ["matric_ajudante"], name: "index_mapas_on_matric_ajudante"
    t.index ["matric_ajudante_2"], name: "index_mapas_on_matric_ajudante_2"
    t.index ["matric_motorista"], name: "index_mapas_on_matric_motorista"
    t.check_constraint "cargo_override IS NULL OR (cargo_override::text = ANY (ARRAY['motorista'::character varying::text, 'van'::character varying::text, 'ajudante'::character varying::text]))", name: "mapa_valid_cargo_override"
    t.check_constraint "entrega::text = ANY (ARRAY['Rota'::character varying, 'AS'::character varying]::text[])", name: "mapas_valid_entrega"
  end

  create_table "meeting_minute_edits", force: :cascade do |t|
    t.bigint "meeting_minute_id", null: false
    t.bigint "user_id", null: false
    t.jsonb "changes_snapshot", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["meeting_minute_id"], name: "index_meeting_minute_edits_on_meeting_minute_id"
    t.index ["user_id"], name: "index_meeting_minute_edits_on_user_id"
  end

  create_table "meeting_minutes", force: :cascade do |t|
    t.bigint "action_plan_id", null: false
    t.bigint "creator_id", null: false
    t.string "title", null: false
    t.date "meeting_date", null: false
    t.string "status", default: "processing", null: false
    t.text "transcript"
    t.text "summary"
    t.jsonb "decisions", default: [], null: false
    t.jsonb "pending_items", default: [], null: false
    t.jsonb "tasks_suggestions", default: [], null: false
    t.text "error_message"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.jsonb "participants", default: [], null: false
    t.boolean "tasks_created", default: false, null: false
    t.bigint "collaborator_id"
    t.jsonb "original_decisions", default: [], null: false
    t.jsonb "original_pending_items", default: [], null: false
    t.text "original_summary"
    t.index ["action_plan_id"], name: "index_meeting_minutes_on_action_plan_id"
    t.index ["collaborator_id"], name: "index_meeting_minutes_on_collaborator_id"
    t.index ["creator_id"], name: "index_meeting_minutes_on_creator_id"
  end

  create_table "notifications", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "actor_id"
    t.string "notifiable_type"
    t.bigint "notifiable_id"
    t.string "kind", null: false
    t.string "title", null: false
    t.text "body"
    t.string "action_text"
    t.string "action_url"
    t.datetime "read_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["actor_id"], name: "index_notifications_on_actor_id"
    t.index ["kind", "created_at"], name: "index_notifications_on_kind_and_created_at"
    t.index ["notifiable_type", "notifiable_id"], name: "index_notifications_on_notifiable"
    t.index ["user_id", "read_at", "created_at"], name: "index_notifications_on_user_id_and_read_at_and_created_at"
    t.index ["user_id"], name: "index_notifications_on_user_id"
  end

  create_table "operators", force: :cascade do |t|
    t.string "matricula"
    t.string "nome"
    t.string "cpf"
    t.date "data_nascimento"
    t.integer "turno"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "autonomy", default: false, null: false
    t.boolean "active", default: true, null: false
    t.date "retired_at"
    t.bigint "employee_id"
    t.index ["active"], name: "index_operators_on_active"
    t.index ["employee_id"], name: "index_operators_on_employee_id"
  end

  create_table "parametro_calculos", force: :cascade do |t|
    t.string "nome"
    t.float "valor"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "categoria"
  end

  create_table "parking_layouts", force: :cascade do |t|
    t.jsonb "assignments", default: {}, null: false
    t.integer "lock_version", default: 0, null: false
    t.bigint "updated_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["updated_by_id"], name: "index_parking_layouts_on_updated_by_id"
    t.check_constraint "id = 1", name: "parking_layouts_singleton"
  end

  create_table "pcd_changes", force: :cascade do |t|
    t.bigint "pcd_plan_id", null: false
    t.bigint "user_id"
    t.string "action", null: false
    t.string "reason", null: false
    t.jsonb "details", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["pcd_plan_id"], name: "index_pcd_changes_on_pcd_plan_id"
    t.index ["user_id"], name: "index_pcd_changes_on_user_id"
  end

  create_table "pcd_imports", force: :cascade do |t|
    t.bigint "pcd_plan_id", null: false
    t.bigint "user_id"
    t.string "filename", null: false
    t.string "digest", null: false
    t.jsonb "details", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["pcd_plan_id"], name: "index_pcd_imports_on_pcd_plan_id"
    t.index ["user_id"], name: "index_pcd_imports_on_user_id"
  end

  create_table "pcd_plans", force: :cascade do |t|
    t.date "date", null: false
    t.jsonb "details", default: {}, null: false
    t.integer "lock_version", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["date"], name: "index_pcd_plans_on_date", unique: true
  end

  create_table "people_cycle_feedbacks", force: :cascade do |t|
    t.string "cycle", null: false
    t.string "employee_name", null: false
    t.string "employee_key", null: false
    t.string "stage", null: false
    t.text "response", null: false
    t.string "profile"
    t.bigint "employee_id"
    t.bigint "imported_by_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["cycle", "employee_key", "stage"], name: "index_people_feedback_unique", unique: true
    t.index ["imported_by_id"], name: "index_people_cycle_feedbacks_on_imported_by_id"
    t.index ["profile", "employee_id"], name: "index_people_cycle_feedbacks_on_profile_and_employee_id"
  end

  create_table "plates", force: :cascade do |t|
    t.string "placa"
    t.string "setor"
    t.string "perfil"
    t.string "tipo"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "active", default: true, null: false
    t.date "retired_at"
    t.index ["active"], name: "index_plates_on_active"
  end

  create_table "push_devices", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "token", limit: 2048, null: false
    t.string "session_binding", null: false
    t.datetime "last_seen_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["token"], name: "index_push_devices_on_token", unique: true
    t.index ["user_id", "session_binding"], name: "index_push_devices_on_user_id_and_session_binding"
    t.index ["user_id"], name: "index_push_devices_on_user_id"
  end

  create_table "remuneration_category_values", force: :cascade do |t|
    t.bigint "vehicle_remuneration_id", null: false
    t.bigint "budget_category_id", null: false
    t.decimal "value", precision: 15, scale: 2, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["budget_category_id"], name: "index_remuneration_category_values_on_budget_category_id"
    t.index ["vehicle_remuneration_id", "budget_category_id"], name: "index_rcv_on_vehicle_and_budget", unique: true
    t.index ["vehicle_remuneration_id"], name: "index_remuneration_category_values_on_vehicle_remuneration_id"
  end

  create_table "remuneration_periods", force: :cascade do |t|
    t.string "label", null: false
    t.date "start_date", null: false
    t.date "end_date", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["label"], name: "index_remuneration_periods_on_label", unique: true
  end

  create_table "routine_activities", force: :cascade do |t|
    t.bigint "routine_id", null: false
    t.bigint "user_id", null: false
    t.bigint "routine_value_id"
    t.integer "activity_type", default: 0, null: false
    t.string "previous_value"
    t.string "new_value"
    t.jsonb "metadata", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["activity_type"], name: "index_routine_activities_on_activity_type"
    t.index ["routine_id", "created_at"], name: "index_routine_activities_on_routine_id_and_created_at"
    t.index ["routine_id"], name: "index_routine_activities_on_routine_id"
    t.index ["routine_value_id"], name: "index_routine_activities_on_routine_value_id"
    t.index ["user_id"], name: "index_routine_activities_on_user_id"
  end

  create_table "routine_categories", force: :cascade do |t|
    t.bigint "routine_template_id", null: false
    t.string "name", null: false
    t.integer "position", default: 0, null: false
    t.boolean "collapsed", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "bucket_id"
    t.index ["bucket_id"], name: "index_routine_categories_on_bucket_id", unique: true
    t.index ["routine_template_id", "name"], name: "index_routine_categories_on_routine_template_id_and_name", unique: true, where: "(bucket_id IS NULL)"
    t.index ["routine_template_id", "position"], name: "index_routine_categories_on_routine_template_id_and_position"
    t.index ["routine_template_id"], name: "index_routine_categories_on_routine_template_id"
  end

  create_table "routine_category_buckets", force: :cascade do |t|
    t.bigint "action_plan_id", null: false
    t.bigint "routine_category_id", null: false
    t.bigint "bucket_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["action_plan_id", "routine_category_id"], name: "idx_unique_plan_routine_category", unique: true
    t.index ["action_plan_id"], name: "index_routine_category_buckets_on_action_plan_id"
    t.index ["bucket_id"], name: "index_routine_category_buckets_on_bucket_id"
    t.index ["routine_category_id"], name: "index_routine_category_buckets_on_routine_category_id"
  end

  create_table "routine_comments", force: :cascade do |t|
    t.bigint "routine_value_id", null: false
    t.bigint "user_id", null: false
    t.text "body", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["routine_value_id"], name: "index_routine_comments_on_routine_value_id"
    t.index ["user_id"], name: "index_routine_comments_on_user_id"
  end

  create_table "routine_indicator_assignments", force: :cascade do |t|
    t.bigint "routine_indicator_id", null: false
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["routine_indicator_id", "user_id"], name: "idx_on_routine_indicator_id_user_id_cb3182f4a7", unique: true
    t.index ["user_id"], name: "index_routine_indicator_assignments_on_user_id"
  end

  create_table "routine_indicator_labels", force: :cascade do |t|
    t.bigint "routine_indicator_id", null: false
    t.bigint "label_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["label_id"], name: "index_routine_indicator_labels_on_label_id"
    t.index ["routine_indicator_id", "label_id"], name: "idx_unique_routine_indicator_label", unique: true
    t.index ["routine_indicator_id"], name: "index_routine_indicator_labels_on_routine_indicator_id"
  end

  create_table "routine_indicator_targets", force: :cascade do |t|
    t.bigint "routine_indicator_id", null: false
    t.string "goal", null: false
    t.date "starts_at", null: false
    t.date "ends_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["routine_indicator_id", "starts_at"], name: "idx_indicator_targets_start"
    t.index ["routine_indicator_id"], name: "index_routine_indicator_targets_on_routine_indicator_id"
  end

  create_table "routine_indicators", force: :cascade do |t|
    t.bigint "routine_category_id", null: false
    t.string "name", null: false
    t.text "description"
    t.integer "position", default: 0, null: false
    t.integer "calculation_type", default: 0, null: false
    t.integer "value_type", default: 0, null: false
    t.integer "goal_direction", default: 0, null: false
    t.boolean "required", default: false, null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "response_frequency", default: 0, null: false
    t.bigint "source_indicator_id"
    t.index ["routine_category_id", "position"], name: "index_routine_indicators_on_routine_category_id_and_position"
    t.index ["routine_category_id", "source_indicator_id"], name: "idx_unique_adapted_gerot_indicator", unique: true, where: "(source_indicator_id IS NOT NULL)"
    t.index ["routine_category_id"], name: "index_routine_indicators_on_routine_category_id"
    t.index ["source_indicator_id"], name: "index_routine_indicators_on_source_indicator_id"
  end

  create_table "routine_templates", force: :cascade do |t|
    t.string "name", null: false
    t.text "description"
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "sector", default: 0, null: false
    t.bigint "action_plan_id"
    t.index ["action_plan_id"], name: "index_routine_templates_on_action_plan_id", unique: true
    t.index ["name"], name: "index_routine_templates_on_name", unique: true
  end

  create_table "routine_values", force: :cascade do |t|
    t.bigint "routine_id", null: false
    t.bigint "routine_indicator_id", null: false
    t.date "reference_date", null: false
    t.string "value"
    t.bigint "updated_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "automation_rule_id"
    t.index ["automation_rule_id"], name: "index_routine_values_on_automation_rule_id"
    t.index ["routine_id", "routine_indicator_id", "reference_date"], name: "idx_unique_routine_value", unique: true
    t.index ["routine_id"], name: "index_routine_values_on_routine_id"
    t.index ["routine_indicator_id"], name: "index_routine_values_on_routine_indicator_id"
    t.index ["updated_by_id"], name: "index_routine_values_on_updated_by_id"
  end

  create_table "routines", force: :cascade do |t|
    t.bigint "routine_template_id", null: false
    t.bigint "created_by_id", null: false
    t.string "title"
    t.date "period_start", null: false
    t.date "period_end", null: false
    t.integer "status", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.jsonb "selected_indicator_ids", default: [], null: false
    t.integer "weekly_reference_weekday"
    t.integer "monthly_reference_day"
    t.bigint "action_plan_id"
    t.integer "task_generation_mode", default: 0, null: false
    t.index ["action_plan_id", "routine_template_id", "period_start", "period_end"], name: "idx_unique_plan_routine_period", unique: true, where: "(action_plan_id IS NOT NULL)"
    t.index ["action_plan_id"], name: "index_routines_on_action_plan_id"
    t.index ["created_by_id"], name: "index_routines_on_created_by_id"
    t.index ["routine_template_id", "period_start", "period_end"], name: "idx_unique_legacy_routine_period", unique: true, where: "(action_plan_id IS NULL)"
    t.index ["routine_template_id"], name: "index_routines_on_routine_template_id"
  end

  create_table "stress_test_events", force: :cascade do |t|
    t.bigint "plate_id"
    t.string "placa"
    t.string "mapa"
    t.string "fase"
    t.date "operation_date"
    t.time "operation_time"
    t.string "motorista"
    t.string "destino"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "stress_test_import_id"
    t.index ["plate_id"], name: "index_stress_test_events_on_plate_id"
    t.index ["stress_test_import_id"], name: "index_stress_test_events_on_stress_test_import_id"
  end

  create_table "stress_test_imports", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.datetime "imported_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_stress_test_imports_on_user_id"
  end

  create_table "suppliers", force: :cascade do |t|
    t.string "name"
    t.string "cnpj"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "situation"
    t.string "email"
    t.string "phone"
    t.string "street"
    t.string "number"
    t.string "complement"
    t.string "neighborhood"
    t.string "city"
    t.string "state"
    t.string "zip_code"
    t.string "supplier_type", default: "other", null: false
    t.string "fantasy_name"
  end

  create_table "task_activities", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "task_id", null: false
    t.bigint "user_id", null: false
    t.string "activity_type"
    t.text "old_value"
    t.text "new_value"
    t.jsonb "metadata"
    t.index ["task_id"], name: "index_task_activities_on_task_id"
    t.index ["user_id"], name: "index_task_activities_on_user_id"
  end

  create_table "task_assignments", force: :cascade do |t|
    t.bigint "task_id", null: false
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["task_id", "user_id"], name: "index_task_assignments_on_task_id_and_user_id", unique: true
    t.index ["task_id"], name: "index_task_assignments_on_task_id"
    t.index ["user_id"], name: "index_task_assignments_on_user_id"
  end

  create_table "task_labels", force: :cascade do |t|
    t.bigint "task_id", null: false
    t.bigint "label_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["label_id"], name: "index_task_labels_on_label_id"
    t.index ["task_id"], name: "index_task_labels_on_task_id"
  end

  create_table "tasklist_items", force: :cascade do |t|
    t.string "content"
    t.boolean "completed"
    t.bigint "tasklist_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["tasklist_id"], name: "index_tasklist_items_on_tasklist_id"
  end

  create_table "tasklists", force: :cascade do |t|
    t.string "title"
    t.bigint "task_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["task_id"], name: "index_tasklists_on_task_id"
  end

  create_table "tasks", force: :cascade do |t|
    t.string "title"
    t.text "description"
    t.datetime "start_at"
    t.datetime "due_at"
    t.datetime "completed_at"
    t.integer "position"
    t.bigint "bucket_id", null: false
    t.bigint "creator_id", null: false
    t.bigint "assignee_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "status", default: 0, null: false
    t.boolean "completed"
    t.string "recurrence"
    t.boolean "due_notification_enabled", default: false, null: false
    t.datetime "due_notification_sent_at"
    t.boolean "clone_tasklist_on_recurrence", default: false, null: false
    t.datetime "early_due_notification_sent_at"
    t.bigint "routine_value_id"
    t.bigint "routine_comment_id"
    t.index ["assignee_id"], name: "index_tasks_on_assignee_id"
    t.index ["bucket_id"], name: "index_tasks_on_bucket_id"
    t.index ["creator_id"], name: "index_tasks_on_creator_id"
    t.index ["due_notification_enabled", "due_notification_sent_at", "due_at"], name: "index_tasks_on_due_notification_status"
    t.index ["routine_comment_id"], name: "index_tasks_on_routine_comment_id", unique: true
    t.index ["routine_value_id"], name: "index_tasks_on_routine_value_id"
  end

  create_table "time_off_changes", force: :cascade do |t|
    t.bigint "time_off_schedule_id", null: false
    t.bigint "time_off_membership_id"
    t.bigint "user_id"
    t.date "date", null: false
    t.jsonb "details", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["time_off_membership_id"], name: "index_time_off_changes_on_time_off_membership_id"
    t.index ["time_off_schedule_id"], name: "index_time_off_changes_on_time_off_schedule_id"
    t.index ["user_id"], name: "index_time_off_changes_on_user_id"
  end

  create_table "time_off_daily_plans", force: :cascade do |t|
    t.bigint "time_off_schedule_id", null: false
    t.date "date", null: false
    t.jsonb "details", default: {}, null: false
    t.string "dimensioning_signature", null: false
    t.string "reason", null: false
    t.integer "lock_version", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["time_off_schedule_id", "date"], name: "time_off_one_plan_per_day", unique: true
    t.index ["time_off_schedule_id"], name: "index_time_off_daily_plans_on_time_off_schedule_id"
  end

  create_table "time_off_memberships", force: :cascade do |t|
    t.bigint "time_off_schedule_id", null: false
    t.bigint "driver_id"
    t.bigint "ajudante_id"
    t.string "group_code", null: false
    t.date "starts_on", null: false
    t.date "ends_on"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "fixed_weekday"
    t.string "pilot_key"
    t.string "standard_operation"
    t.bigint "employee_id"
    t.datetime "cancelled_at"
    t.index ["ajudante_id"], name: "index_time_off_memberships_on_ajudante_id"
    t.index ["driver_id"], name: "index_time_off_memberships_on_driver_id"
    t.index ["employee_id"], name: "index_time_off_memberships_on_employee_id"
    t.index ["time_off_schedule_id", "ajudante_id"], name: "time_off_current_helper", unique: true, where: "((ends_on IS NULL) AND (ajudante_id IS NOT NULL) AND (cancelled_at IS NULL))"
    t.index ["time_off_schedule_id", "driver_id"], name: "time_off_current_driver", unique: true, where: "((ends_on IS NULL) AND (driver_id IS NOT NULL) AND (cancelled_at IS NULL))"
    t.index ["time_off_schedule_id", "pilot_key"], name: "time_off_pilot_slot", unique: true, where: "(pilot_key IS NOT NULL)"
    t.index ["time_off_schedule_id"], name: "index_time_off_memberships_on_time_off_schedule_id"
    t.check_constraint "(driver_id IS NOT NULL) <> (ajudante_id IS NOT NULL)", name: "time_off_exactly_one_person"
    t.check_constraint "ends_on IS NULL OR ends_on >= starts_on", name: "time_off_valid_membership_dates"
    t.check_constraint "fixed_weekday IS NULL OR fixed_weekday >= 1 AND fixed_weekday <= 6", name: "time_off_valid_fixed_weekday"
    t.check_constraint "group_code::text = ANY (ARRAY['A'::character varying::text, 'B'::character varying::text, 'C'::character varying::text, 'D'::character varying::text, 'E'::character varying::text, 'F'::character varying::text, 'FIXO'::character varying::text])", name: "time_off_valid_group"
    t.check_constraint "standard_operation IS NULL OR group_code::text = 'FIXO'::text AND fixed_weekday = 6 AND (standard_operation::text = ANY (ARRAY['vespertina'::character varying, 'as'::character varying]::text[]))", name: "time_off_valid_standard_operation"
  end

  create_table "time_off_overrides", force: :cascade do |t|
    t.bigint "time_off_membership_id", null: false
    t.date "date", null: false
    t.string "status", null: false
    t.string "reason", null: false
    t.integer "lock_version", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["time_off_membership_id", "date"], name: "time_off_one_override_per_day", unique: true
    t.index ["time_off_membership_id"], name: "index_time_off_overrides_on_time_off_membership_id"
    t.check_constraint "status::text = ANY (ARRAY['working'::character varying::text, 'off'::character varying::text, 'unavailable'::character varying::text])", name: "time_off_valid_status"
  end

  create_table "time_off_schedules", force: :cascade do |t|
    t.string "name", null: false
    t.date "starts_on", null: false
    t.date "ends_on", null: false
    t.date "rotation_anchor", null: false
    t.boolean "recurring", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.jsonb "ignored_group_suggestions", default: [], null: false
  end

  create_table "time_off_vacations", force: :cascade do |t|
    t.bigint "time_off_schedule_id", null: false
    t.bigint "time_off_membership_id", null: false
    t.date "starts_on", null: false
    t.date "ends_on", null: false
    t.text "reason", null: false
    t.datetime "cancelled_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["time_off_membership_id"], name: "index_time_off_vacations_on_time_off_membership_id"
    t.index ["time_off_schedule_id"], name: "index_time_off_vacations_on_time_off_schedule_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "role"
    t.string "name"
    t.integer "sector"
    t.boolean "active", default: true, null: false
    t.date "retired_at"
    t.string "color_theme", default: "blue_teal", null: false
    t.boolean "action_plan_inbox_collapsed", default: false, null: false
    t.boolean "daily_summary_enabled", default: false, null: false
    t.datetime "daily_summary_next_run_at"
    t.string "preferred_ai_model"
    t.index ["active"], name: "index_users_on_active"
    t.index ["daily_summary_next_run_at"], name: "index_users_on_daily_summary_next_run_at", where: "((daily_summary_enabled = true) AND (active = true))"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
  end

  create_table "variable_closings", force: :cascade do |t|
    t.bigint "employee_id", null: false
    t.bigint "user_id"
    t.integer "year", null: false
    t.integer "month", null: false
    t.integer "revision", null: false
    t.text "reason", null: false
    t.jsonb "result", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "legacy_baseline", default: false, null: false
    t.string "sector", default: "du", null: false
    t.index ["employee_id", "sector", "year", "month", "revision"], name: "index_variable_closings_revision", unique: true
    t.index ["employee_id"], name: "index_variable_closings_on_employee_id"
    t.index ["sector", "year", "month", "employee_id", "revision"], name: "index_variable_closings_history"
    t.index ["user_id"], name: "index_variable_closings_on_user_id"
    t.check_constraint "sector::text = ANY (ARRAY['du'::character varying::text, 'az'::character varying::text])", name: "variable_closing_valid_sector"
  end

  create_table "vehicle_remunerations", force: :cascade do |t|
    t.bigint "remuneration_period_id", null: false
    t.string "vehicle_type", null: false
    t.integer "fleet_quantity", default: 0
    t.decimal "km_remunerated", precision: 12, scale: 2
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["remuneration_period_id", "vehicle_type"], name: "index_vr_on_period_and_vehicle", unique: true
    t.index ["remuneration_period_id"], name: "index_vehicle_remunerations_on_remuneration_period_id"
  end

  create_table "wms_tasks", force: :cascade do |t|
    t.bigint "operator_id", null: false
    t.string "task_type"
    t.string "plate"
    t.string "task_code"
    t.string "pallet"
    t.datetime "started_at"
    t.datetime "ended_at"
    t.integer "duration", default: 0
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "source_key"
    t.bigint "az_rv_import_id"
    t.bigint "employee_id"
    t.index ["az_rv_import_id"], name: "index_wms_tasks_on_az_rv_import_id"
    t.index ["employee_id"], name: "index_wms_tasks_on_employee_id"
    t.index ["operator_id"], name: "index_wms_tasks_on_operator_id"
    t.index ["source_key"], name: "index_wms_tasks_on_source_key", unique: true, where: "(source_key IS NOT NULL)"
    t.index ["started_at"], name: "index_wms_tasks_on_started_at"
    t.index ["task_code"], name: "index_wms_tasks_on_task_code"
  end

  add_foreign_key "action_plans", "users"
  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "ai_action_requests", "ai_conversations"
  add_foreign_key "ai_action_requests", "ai_messages", on_delete: :nullify
  add_foreign_key "ai_action_requests", "users"
  add_foreign_key "ai_api_requests", "users", on_delete: :nullify
  add_foreign_key "ai_conversations", "users"
  add_foreign_key "ai_messages", "ai_conversations"
  add_foreign_key "ajudantes", "employees"
  add_foreign_key "automation_rules", "action_plans", column: "replicated_for_plan_id", on_delete: :nullify
  add_foreign_key "automation_rules", "automation_rules", column: "replicated_from_rule_id", on_delete: :nullify
  add_foreign_key "automation_rules", "users"
  add_foreign_key "automation_runs", "automation_rules"
  add_foreign_key "automation_runs", "users", column: "actor_id", on_delete: :nullify
  add_foreign_key "az_ajudantes", "employees"
  add_foreign_key "az_rv_imports", "users"
  add_foreign_key "az_rv_on_demand_activities", "az_rv_imports"
  add_foreign_key "az_rv_on_demand_activities", "employees"
  add_foreign_key "az_rv_points", "az_rv_imports"
  add_foreign_key "az_rv_points", "employees"
  add_foreign_key "az_rv_tasks", "az_rv_imports"
  add_foreign_key "az_rv_tasks", "employees"
  add_foreign_key "buckets", "action_plans"
  add_foreign_key "buckets", "users"
  add_foreign_key "checklist_defects", "checklists"
  add_foreign_key "checklist_items", "checklist_templates"
  add_foreign_key "checklist_occurrences", "employees"
  add_foreign_key "checklist_occurrences", "tasks"
  add_foreign_key "checklist_occurrences", "users", column: "cancelled_by_id"
  add_foreign_key "checklist_occurrences", "users", column: "recorded_by_id"
  add_foreign_key "checklist_photos", "checklists"
  add_foreign_key "checklist_responses", "checklist_items"
  add_foreign_key "checklist_responses", "checklists"
  add_foreign_key "checklists", "checklist_templates"
  add_foreign_key "checklists", "plates", on_delete: :nullify
  add_foreign_key "checklists", "users"
  add_foreign_key "comments", "tasks"
  add_foreign_key "comments", "users"
  add_foreign_key "daily_summaries", "users"
  add_foreign_key "drivers", "employees"
  add_foreign_key "employee_career_events", "employees"
  add_foreign_key "employee_career_events", "users"
  add_foreign_key "employee_names", "employees"
  add_foreign_key "employee_roles", "employees"
  add_foreign_key "employee_roles", "users", column: "created_by_id"
  add_foreign_key "fleet_availabilities", "users"
  add_foreign_key "fleet_availabilities", "users", column: "locked_by_id"
  add_foreign_key "fleet_availability_changes", "fleet_availability_items"
  add_foreign_key "fleet_availability_changes", "suppliers"
  add_foreign_key "fleet_availability_changes", "users"
  add_foreign_key "fleet_availability_items", "fleet_availabilities"
  add_foreign_key "fleet_availability_items", "plates"
  add_foreign_key "fleet_availability_items", "suppliers"
  add_foreign_key "fleet_dimensioning_standard_plates", "fleet_dimensionings"
  add_foreign_key "fleet_dimensioning_standard_plates", "plates"
  add_foreign_key "hidden_action_plans", "action_plans"
  add_foreign_key "hidden_action_plans", "users"
  add_foreign_key "invoice_email_import_settings", "budget_categories"
  add_foreign_key "invoice_email_import_settings", "cost_centers", column: "fallback_cost_center_id"
  add_foreign_key "invoice_email_import_settings", "users", column: "purchaser_id"
  add_foreign_key "invoice_email_imports", "invoices"
  add_foreign_key "invoice_goal_categories", "budget_categories"
  add_foreign_key "invoice_goal_categories", "invoice_goals"
  add_foreign_key "invoice_numbers", "cost_centers"
  add_foreign_key "invoice_numbers", "invoices"
  add_foreign_key "invoices", "budget_categories"
  add_foreign_key "invoices", "suppliers"
  add_foreign_key "invoices", "users", column: "created_by_id"
  add_foreign_key "invoices", "users", column: "purchaser_id"
  add_foreign_key "labels", "action_plans"
  add_foreign_key "mapa_cargo_overrides", "mapas"
  add_foreign_key "mapa_cargo_overrides", "users"
  add_foreign_key "mapas", "users", column: "cargo_override_user_id"
  add_foreign_key "meeting_minute_edits", "meeting_minutes"
  add_foreign_key "meeting_minute_edits", "users"
  add_foreign_key "meeting_minutes", "action_plans"
  add_foreign_key "meeting_minutes", "users", column: "collaborator_id"
  add_foreign_key "meeting_minutes", "users", column: "creator_id"
  add_foreign_key "notifications", "users"
  add_foreign_key "notifications", "users", column: "actor_id"
  add_foreign_key "operators", "employees"
  add_foreign_key "parking_layouts", "users", column: "updated_by_id"
  add_foreign_key "pcd_changes", "pcd_plans"
  add_foreign_key "pcd_changes", "users", on_delete: :nullify
  add_foreign_key "pcd_imports", "pcd_plans"
  add_foreign_key "pcd_imports", "users", on_delete: :nullify
  add_foreign_key "people_cycle_feedbacks", "users", column: "imported_by_id"
  add_foreign_key "push_devices", "users"
  add_foreign_key "remuneration_category_values", "budget_categories"
  add_foreign_key "remuneration_category_values", "vehicle_remunerations"
  add_foreign_key "routine_activities", "routine_values"
  add_foreign_key "routine_activities", "routines"
  add_foreign_key "routine_activities", "users"
  add_foreign_key "routine_categories", "buckets"
  add_foreign_key "routine_categories", "routine_templates"
  add_foreign_key "routine_category_buckets", "action_plans"
  add_foreign_key "routine_category_buckets", "buckets"
  add_foreign_key "routine_category_buckets", "routine_categories"
  add_foreign_key "routine_comments", "routine_values"
  add_foreign_key "routine_comments", "users"
  add_foreign_key "routine_indicator_assignments", "routine_indicators"
  add_foreign_key "routine_indicator_assignments", "users"
  add_foreign_key "routine_indicator_labels", "labels"
  add_foreign_key "routine_indicator_labels", "routine_indicators"
  add_foreign_key "routine_indicator_targets", "routine_indicators"
  add_foreign_key "routine_indicators", "routine_categories"
  add_foreign_key "routine_indicators", "routine_indicators", column: "source_indicator_id", on_delete: :nullify
  add_foreign_key "routine_templates", "action_plans"
  add_foreign_key "routine_values", "automation_rules", on_delete: :nullify
  add_foreign_key "routine_values", "routine_indicators"
  add_foreign_key "routine_values", "routines"
  add_foreign_key "routine_values", "users", column: "updated_by_id"
  add_foreign_key "routines", "action_plans"
  add_foreign_key "routines", "routine_templates"
  add_foreign_key "routines", "users", column: "created_by_id"
  add_foreign_key "stress_test_events", "plates"
  add_foreign_key "stress_test_events", "stress_test_imports"
  add_foreign_key "stress_test_imports", "users"
  add_foreign_key "task_activities", "tasks"
  add_foreign_key "task_activities", "users"
  add_foreign_key "task_assignments", "tasks"
  add_foreign_key "task_assignments", "users"
  add_foreign_key "task_labels", "labels"
  add_foreign_key "task_labels", "tasks"
  add_foreign_key "tasklist_items", "tasklists", on_delete: :cascade
  add_foreign_key "tasklists", "tasks", on_delete: :cascade
  add_foreign_key "tasks", "buckets"
  add_foreign_key "tasks", "routine_comments", on_delete: :nullify
  add_foreign_key "tasks", "routine_values", on_delete: :nullify
  add_foreign_key "tasks", "users", column: "assignee_id"
  add_foreign_key "tasks", "users", column: "creator_id"
  add_foreign_key "time_off_changes", "time_off_memberships"
  add_foreign_key "time_off_changes", "time_off_schedules"
  add_foreign_key "time_off_changes", "users", on_delete: :nullify
  add_foreign_key "time_off_daily_plans", "time_off_schedules"
  add_foreign_key "time_off_memberships", "ajudantes"
  add_foreign_key "time_off_memberships", "drivers"
  add_foreign_key "time_off_memberships", "employees"
  add_foreign_key "time_off_memberships", "time_off_schedules"
  add_foreign_key "time_off_overrides", "time_off_memberships"
  add_foreign_key "time_off_vacations", "time_off_memberships"
  add_foreign_key "time_off_vacations", "time_off_schedules"
  add_foreign_key "variable_closings", "employees"
  add_foreign_key "variable_closings", "users"
  add_foreign_key "vehicle_remunerations", "remuneration_periods"
  add_foreign_key "wms_tasks", "az_rv_imports"
  add_foreign_key "wms_tasks", "employees"
  add_foreign_key "wms_tasks", "operators"
end
