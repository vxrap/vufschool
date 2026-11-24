require "test_helper"

class AdminLeadsTest < ActionDispatch::IntegrationTest
  setup { sign_in_as(users(:manager)) }

  test "список с фильтрами и поиском" do
    get api_admin_leads_path, params: { status: "new" }, as: :json
    assert_response :ok
    assert_equal [ leads(:fresh).id ], json["leads"].map { it["id"] }
    assert_equal 1, json.dig("meta", "total")

    get api_admin_leads_path, params: { q: "999 123" }, as: :json
    assert_equal [ leads(:fresh).id ], json["leads"].map { it["id"] }

    get api_admin_leads_path, params: { q: "анна" }, as: :json
    assert_equal [ leads(:fresh).id ], json["leads"].map { it["id"] }

    get api_admin_leads_path, params: { q: "%" }, as: :json
    assert_empty json["leads"], "спецсимволы LIKE экранируются"

    get api_admin_leads_path, params: { status: "open", from: "not-a-date" }, as: :json
    assert_response :ok
  end

  test "карточка заявки с лентой" do
    leads(:fresh).add_note!("Перезвонить вечером", by: users(:admin))
    get api_admin_lead_path(leads(:fresh)), as: :json
    assert_response :ok
    assert_equal "+7 (999) 123-45-67", json.dig("lead", "phone_display")
    assert_equal "Перезвонить вечером", json.dig("lead", "events", 0, "body")
    assert_equal "Админ", json.dig("lead", "events", 0, "user_name")
  end

  test "смена статуса и назначение преподавателя попадают в ленту" do
    patch api_admin_lead_path(leads(:fresh)), params: { lead: { status: "in_progress", teacher_id: teachers(:usov).id, consent_at: nil } }, as: :json
    assert_response :ok
    assert_equal "in_progress", json.dig("lead", "status")
    assert_equal "Артём Усов", json.dig("lead", "teacher_name")
    assert_equal %w[status teacher], json.dig("lead", "events").map { it["kind"] }
    assert leads(:fresh).reload.consent_at.present?
  end

  test "несуществующий преподаватель — ошибка валидации, а не 500" do
    patch api_admin_lead_path(leads(:fresh)), params: { lead: { teacher_id: 999_999 } }, as: :json
    assert_response :unprocessable_content
    assert json["errors"].key?("teacher")
  end

  test "без входа ответ тоже не кэшируется" do
    sign_out
    get api_admin_leads_path, as: :json
    assert_response :unauthorized
    assert_equal "no-store", response.headers["Cache-Control"]
  end

  test "неверный статус не сохраняется" do
    patch api_admin_lead_path(leads(:fresh)), params: { lead: { status: "deleted" } }, as: :json
    assert_response :unprocessable_content
    assert_equal "new", leads(:fresh).reload.status
  end

  test "заметки" do
    post api_admin_lead_notes_path(leads(:fresh)), params: { body: "  Мама просит звонить после 18:00 " }, as: :json
    assert_response :created
    assert_equal "Мама просит звонить после 18:00", leads(:fresh).events.last.body

    post api_admin_lead_notes_path(leads(:fresh)), params: { body: " " }, as: :json
    assert_response :bad_request
  end

  test "удалять заявки может только администратор" do
    delete api_admin_lead_path(leads(:fresh)), as: :json
    assert_response :forbidden
    assert Lead.exists?(leads(:fresh).id)

    sign_in_as(users(:admin))
    delete api_admin_lead_path(leads(:fresh)), as: :json
    assert_response :no_content
    assert_not Lead.exists?(leads(:fresh).id)
  end

  test "CSV-выгрузка защищена от формул Excel" do
    get export_api_admin_leads_path
    assert_response :ok
    assert_equal "text/csv; charset=utf-8", response.media_type + "; charset=utf-8"
    body = response.body.force_encoding("UTF-8")
    assert body.start_with?("﻿")
    assert_includes body, "'=HYPERLINK"
    assert_not_includes body, ";=HYPERLINK"
    assert_includes body, "79991234567"
  end

  test "сводка" do
    get api_admin_dashboard_path, as: :json
    assert_response :ok
    assert_equal 1, json.dig("counts", "new")
    assert_equal 30, json["daily"].size
    assert_equal %w[metrika notifications offer photos privacy requisites reviews], json["checklist"].map { it["key"] }.sort
  end
end
