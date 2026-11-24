require "test_helper"

class AdminSettingsUsersTest < ActionDispatch::IntegrationTest
  TOKEN = "123456789:" + ("B" * 35)

  test "настройки: токен бота не отдаётся наружу" do
    SiteSetting.current.update!(telegram_bot_token: TOKEN)
    sign_in_as(users(:admin))
    get api_admin_settings_path, as: :json
    assert_response :ok
    assert json.dig("settings", "telegram_bot_token_set")
    assert_not_includes response.body, TOKEN
  end

  test "настройки: пустое поле токена не стирает его, флаг очистки — стирает" do
    SiteSetting.current.update!(telegram_bot_token: TOKEN)
    sign_in_as(users(:admin))
    patch api_admin_settings_path, params: { settings: { phone: "+7 (900) 000-00-00", telegram_bot_token: "" } }, as: :json
    assert_response :ok
    assert_equal TOKEN, SiteSetting.current.telegram_bot_token

    patch api_admin_settings_path, params: { settings: { clear_telegram_bot_token: true } }, as: :json
    assert_nil SiteSetting.current.telegram_bot_token
  end

  test "настройки: менеджер меняет контент, но не каналы уведомлений" do
    sign_in_as(users(:manager))
    patch api_admin_settings_path, params: { settings: { phone_note: "только звонки", telegram_chat_ids: "-100123", telegram_bot_token: TOKEN,
                                                         credentials: [ { title: "Новая регалия", caption: "" } ] } }, as: :json
    assert_response :ok
    settings = SiteSetting.current
    assert_equal "только звонки", settings.phone_note
    assert_equal "", settings.telegram_chat_ids
    assert_nil settings.telegram_bot_token
    assert_equal [ { "title" => "Новая регалия", "caption" => "" } ], settings.credentials

    post test_notification_api_admin_settings_path, as: :json
    assert_response :forbidden
  end

  test "настройки: опасная ссылка отклоняется" do
    sign_in_as(users(:admin))
    patch api_admin_settings_path, params: { settings: { telegram_url: "javascript:alert(document.cookie)" } }, as: :json
    assert_response :unprocessable_content
    assert json["errors"].key?("telegram_url")
  end

  test "пользователи: только для администратора" do
    sign_in_as(users(:manager))
    get api_admin_users_path, as: :json
    assert_response :forbidden
    post api_admin_users_path, params: { user: { email_address: "x@example.com", name: "X", role: "admin", password: "long-enough-pass" } }, as: :json
    assert_response :forbidden
  end

  test "пользователи: создание, смена пароля завершает сессии" do
    sign_in_as(users(:admin))
    post api_admin_users_path, params: { user: { email_address: "new@example.com", name: "Новый", role: "manager", password: "long-enough-pass" } }, as: :json
    assert_response :created
    user = User.find_by!(email_address: "new@example.com")
    user.sessions.create!

    patch api_admin_user_path(user), params: { user: { password: "another-long-pass" } }, as: :json
    assert_response :ok
    assert_empty user.sessions.reload
  end

  test "пользователи: нельзя отключить себя и последнего администратора" do
    sign_in_as(users(:admin))
    patch api_admin_user_path(users(:admin)), params: { user: { active: false } }, as: :json
    assert_response :unprocessable_content
    patch api_admin_user_path(users(:admin)), params: { user: { role: "manager" } }, as: :json
    assert_response :unprocessable_content
    delete api_admin_user_path(users(:admin)), as: :json
    assert_response :unprocessable_content
    assert users(:admin).reload.admin?
  end

  test "пользователи: отключение завершает сессии" do
    sign_in_as(users(:admin))
    users(:manager).sessions.create!
    patch api_admin_user_path(users(:manager)), params: { user: { active: false } }, as: :json
    assert_response :ok
    assert_empty users(:manager).sessions.reload
  end

  test "профиль: смена пароля требует текущий пароль" do
    sign_in_as(users(:manager))
    other = users(:manager).sessions.create!
    patch api_admin_profile_path, params: { user: { password: "brand-new-password", current_password: "wrong" } }, as: :json
    assert_response :unprocessable_content

    patch api_admin_profile_path, params: { user: { password: "brand-new-password", current_password: "correct-horse-battery" } }, as: :json
    assert_response :ok
    assert users(:manager).reload.authenticate("brand-new-password")
    assert_not Session.exists?(other.id), "другие сессии завершены"
    assert_equal 1, users(:manager).sessions.count, "этому устройству выдана одна новая сессия"
    get api_admin_profile_path, as: :json
    assert_response :ok, "работа продолжается без повторного входа"
  end

  test "профиль: нельзя повысить себе роль" do
    sign_in_as(users(:manager))
    patch api_admin_profile_path, params: { user: { role: "admin", active: true, name: "Менеджер" } }, as: :json
    assert_response :ok
    assert_equal "manager", users(:manager).reload.role
  end
end
