require "test_helper"

class SiteSettingTest < ActiveSupport::TestCase
  test "создаётся с текстами из макета" do
    settings = SiteSetting.current
    assert_equal "+7 (993) 605-52-10", settings.phone
    assert_equal "tel:+79936055210", settings.phone_href
    assert_equal 4, settings.goals.size
    assert_equal settings, SiteSetting.current
  end

  test "ссылки — только https" do
    settings = SiteSetting.current
    settings.telegram_url = "javascript:alert(1)"
    settings.vk_url = "http://vk.com/school"
    assert_not settings.valid?
    assert settings.errors.of_kind?(:telegram_url, :https_url)
    assert settings.errors.of_kind?(:vk_url, :https_url)
  end

  test "списки чистятся от пустых элементов и лишних ключей" do
    settings = SiteSetting.current
    settings.credentials = [ { "title" => "  Победитель  ", "caption" => "", "evil" => "x" }, { "title" => "", "caption" => "" }, "строка" ]
    settings.price_included = [ "Домашки", "", nil, { "x" => 1 } ]
    assert_equal [ { "title" => "Победитель", "caption" => "" } ], settings.credentials
    assert_equal [ "Домашки" ], settings.price_included
  end

  test "иконки и цели — только из списка" do
    settings = SiteSetting.current
    settings.benefits = [ { "icon" => "<script>", "title" => "Т", "text" => "" } ]
    settings.goals = [ { "tag" => "", "title" => "Т", "text" => "", "goal" => "hack" } ]
    assert_not settings.valid?
    assert settings.errors.key?(:benefits)
    assert settings.errors.key?(:goals)
  end

  test "токен бота шифруется в базе" do
    settings = SiteSetting.current
    token = "123456789:" + ("A" * 35)
    settings.update!(telegram_bot_token: token)
    raw = SiteSetting.connection.select_value("SELECT telegram_bot_token FROM site_settings WHERE id = #{settings.id.to_i}")
    assert_not_includes raw, token
    assert_equal token, SiteSetting.current.telegram_bot_token
  end

  test "проверяет chat id и почты для уведомлений" do
    settings = SiteSetting.current
    settings.telegram_chat_ids = "-1001234567890, @school_chat, bad id"
    settings.notify_emails = "a@example.com, nope"
    assert_not settings.valid?
    assert settings.errors.key?(:telegram_chat_ids)
    assert settings.errors.key?(:notify_emails)
  end
end
