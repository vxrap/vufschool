require "test_helper"

class AdminAuthTest < ActionDispatch::IntegrationTest
  PASSWORD = "correct-horse-battery"

  def login(email, password = PASSWORD)
    post api_admin_session_path, params: { email_address: email, password: password }, as: :json
  end

  test "без входа API админки закрыто" do
    [ api_admin_leads_path, api_admin_dashboard_path, api_admin_settings_path, api_admin_teachers_path ].each do |path|
      get path, as: :json
      assert_response :unauthorized, path
    end
  end

  test "вход, сессия и выход" do
    get api_admin_session_path, as: :json
    assert_nil json["user"]
    assert json["csrf_token"].present?

    login("ADMIN@example.com ")
    assert_response :created
    assert_equal "admin@example.com", json.dig("user", "email_address")
    assert_not json["user"].key?("password_digest")
    assert users(:admin).reload.last_sign_in_at.present?

    get api_admin_leads_path, as: :json
    assert_response :ok

    delete api_admin_session_path, as: :json
    assert_response :ok
    get api_admin_leads_path, as: :json
    assert_response :unauthorized
  end

  test "неверный пароль и отключённый пользователь получают одинаковый ответ" do
    login("admin@example.com", "wrong-password")
    assert_response :unauthorized
    wrong = json["error"]

    login("former@example.com")
    assert_response :unauthorized
    assert_equal wrong, json["error"]

    login("nobody@example.com")
    assert_response :unauthorized
    assert_equal wrong, json["error"]
  end

  test "подбор пароля ограничен" do
    6.times { login("admin@example.com", "wrong-password") }
    login("admin@example.com")
    assert_response :too_many_requests
  end

  test "сессия отключённого пользователя перестаёт работать сразу" do
    sign_in_as(users(:manager))
    get api_admin_leads_path, as: :json
    assert_response :ok

    users(:manager).update!(active: false)
    get api_admin_leads_path, as: :json
    assert_response :unauthorized
  end

  test "сессия истекает после двух недель без активности" do
    sign_in_as(users(:manager))
    Current.session.update_column(:updated_at, 15.days.ago)
    get api_admin_leads_path, as: :json
    assert_response :unauthorized
    assert_not Session.exists?(Current.session.id)
  end

  test "поддельная cookie не даёт доступа" do
    session = users(:admin).sessions.create!
    cookies[Authentication::COOKIE] = session.id.to_s
    get api_admin_leads_path, as: :json
    assert_response :unauthorized
  end

  test "с включённым CSRF вход без токена отклоняется, с токеном — проходит" do
    with_forgery_protection do
      login("admin@example.com")
      assert_response :unprocessable_content

      get api_admin_session_path, as: :json
      old_token = json["csrf_token"]
      post api_admin_session_path, params: { email_address: "admin@example.com", password: PASSWORD },
                                   headers: { "X-CSRF-Token" => old_token }, as: :json
      assert_response :created
      fresh_token = json["csrf_token"]

      patch api_admin_settings_path, params: { settings: { phone_note: "x" } }, as: :json
      assert_response :unprocessable_content
      patch api_admin_settings_path, params: { settings: { phone_note: "x" } }, headers: { "X-CSRF-Token" => old_token }, as: :json
      assert_response :unprocessable_content, "после входа старый токен недействителен"
      patch api_admin_settings_path, params: { settings: { phone_note: "звонок" } }, headers: { "X-CSRF-Token" => fresh_token }, as: :json
      assert_response :ok
    end
  end

  test "ответы API админки не кэшируются" do
    sign_in_as(users(:admin))
    get api_admin_dashboard_path, as: :json
    assert_equal "no-store", response.headers["Cache-Control"]
  end
end
