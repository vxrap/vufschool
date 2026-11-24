require "test_helper"

# Регрессионные тесты к исправлениям по итогам аудита безопасности (docs/security-audit.md).
class SecurityFixesTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  PASSWORD = "correct-horse-battery"

  def login(email, password = PASSWORD, ip: "203.0.113.10")
    post api_admin_session_path, params: { email_address: email, password: password }, as: :json,
                                 env: { "REMOTE_ADDR" => ip }
  end

  def png_upload
    file = Tempfile.new([ "photo", ".png" ])
    file.binmode
    file.write(Vips::Image.black(64, 48).write_to_buffer(".png"))
    file.rewind
    Rack::Test::UploadedFile.new(file.path, "image/png", true, original_filename: "photo.png")
  end

  # --- Active Storage: анонимная запись и обработка чужих файлов закрыты -------------------

  test "прямые загрузки Active Storage закрыты" do
    with_forgery_protection do
      get root_path
      token = css_select("meta[name=csrf-token]").first["content"]
      body = "%PDF-1.4 dummy"
      post "/rails/active_storage/direct_uploads",
           params: { blob: { filename: "x.pdf", byte_size: body.bytesize, checksum: Digest::MD5.base64digest(body), content_type: "application/pdf" } },
           headers: { "X-CSRF-Token" => token }, as: :json
      assert_response :not_found
    end
    assert_equal 0, ActiveStorage::Blob.count
  end

  test "запись в Disk-сервис закрыта даже с действительным токеном" do
    blob = ActiveStorage::Blob.create_before_direct_upload!(filename: "x.txt", byte_size: 4, checksum: Digest::MD5.base64digest("test"), content_type: "text/plain")
    ActiveStorage::Current.url_options = { host: "www.example.com" }
    url = blob.service_url_for_direct_upload
    put URI(url).path, params: "test", headers: { "Content-Type" => "text/plain" }
    assert_response :not_found
    assert_not blob.service.exist?(blob.key)
  end

  test "прокси отдаёт только фото преподавателей" do
    loose = ActiveStorage::Blob.create_and_upload!(io: StringIO.new(Vips::Image.black(32, 32).write_to_buffer(".png")), filename: "loose.png", content_type: "image/png")
    get "/rails/active_storage/blobs/proxy/#{loose.signed_id}/loose.png"
    assert_response :not_found

    teacher = teachers(:fil)
    teacher.photo.attach(io: StringIO.new(Vips::Image.black(32, 32).write_to_buffer(".jpg")), filename: "t.jpg", content_type: "image/jpeg")
    get Rails.application.routes.url_helpers.rails_storage_proxy_path(teacher.photo, only_path: true)
    assert_response :ok

    card_key = teacher.photo.variant(:card).variation.key
    get "/rails/active_storage/representations/proxy/#{loose.signed_id}/#{card_key}/loose.png"
    assert_response :not_found, "публичный ключ варианта не применяется к чужому файлу"
    get Rails.application.routes.url_helpers.rails_storage_proxy_path(teacher.photo.variant(:card), only_path: true)
    assert_response :ok
  end

  test "фото из прокси кэшируются на сутки, а не навсегда" do
    teacher = teachers(:fil)
    teacher.photo.attach(io: StringIO.new(Vips::Image.black(32, 32).write_to_buffer(".jpg")), filename: "t.jpg", content_type: "image/jpeg")
    [ teacher.photo, teacher.photo.variant(:thumb) ].each do |file|
      get Rails.application.routes.url_helpers.rails_storage_proxy_path(file, only_path: true)
      assert_response :ok
      assert_match(/max-age=86400/, response.headers["Cache-Control"])
      assert_match(/public/, response.headers["Cache-Control"])
      assert_no_match(/immutable/, response.headers["Cache-Control"])
    end
  end

  test "разметка юридической страницы кэшируется по содержимому текста" do
    page = Page.find_or_create_by!(slug: "privacy") { it.title = "Политика"; it.body = "" }
    page.update_column(:body, "## Раздел\n\nПервый вариант")
    get "/privacy"
    assert_includes response.body, "Первый вариант"
    page.update_column(:body, "## Раздел\n\nВторой вариант")
    get "/privacy"
    assert_includes response.body, "Второй вариант"
  end

  test "libvips не запускает небезопасные загрузчики" do
    svg = %(<svg xmlns="http://www.w3.org/2000/svg" width="10" height="10"><rect width="10" height="10"/></svg>)
    assert_raises(Vips::Error) { Vips::Image.new_from_buffer(svg, "").avg }
  end

  # --- Вход: чужой адрес не блокирует владельца ------------------------------------------

  test "неудачные попытки с чужого адреса не блокируют вход сотрудника" do
    6.times { login("admin@example.com", "wrong-password", ip: "198.51.100.66") }
    login("admin@example.com", "wrong-password", ip: "198.51.100.66")
    assert_response :too_many_requests, "атакующий упирается в лимит своего адреса"

    login("admin@example.com", ip: "203.0.113.10")
    assert_response :created, "владелец входит со своего адреса"
  end

  test "распределённый перебор одной почты останавливается предохранителем" do
    LoginThrottle::FAILURE_LIMIT.times { |i| login("admin@example.com", "wrong-password", ip: "198.51.#{i / 5}.#{i % 5 + 1}") }
    login("admin@example.com", ip: "203.0.113.10")
    assert_response :too_many_requests
  end

  test "предохранитель не закрывает вход с устройства, где сотрудник уже входил" do
    device = Api::Admin::SessionsController::DEVICE_COOKIE
    login("admin@example.com", ip: "203.0.113.10")
    assert_response :created
    known_device = cookies[device]
    assert known_device.present?
    assert_no_match(/admin@example\.com/i, known_device, "почта в cookie не видна")

    LoginThrottle::FAILURE_LIMIT.times { |i| login("admin@example.com", "wrong-password", ip: "198.51.#{i / 5}.#{i % 5 + 1}") }
    cookies.delete(device)
    login("admin@example.com", ip: "192.0.2.30")
    assert_response :too_many_requests, "новое устройство ждёт конца окна"

    cookies[device] = known_device
    login("admin@example.com", ip: "192.0.2.31")
    assert_response :created, "устройство, где уже входили, пускает"
  end

  test "адреса одной IPv6-сети /64 делят один лимит" do
    10.times { |i| login("nobody@example.com", "x", ip: "2001:db8:1:2::#{i + 1}") }
    login("nobody@example.com", "x", ip: "2001:db8:1:2::ff")
    assert_response :too_many_requests
    login("nobody@example.com", "x", ip: "2001:db8:1:3::1")
    assert_response :unauthorized, "соседняя /64 — другой клиент"
  end

  # --- Сессии ------------------------------------------------------------------------------

  test "вход в этом браузере удаляет прежнюю сессию" do
    sign_in_as(users(:manager))
    previous = Current.session
    login("admin@example.com")
    assert_response :created
    assert_not Session.exists?(previous.id)
  end

  test "смена пароля в профиле выдаёт новую сессию и гасит старые" do
    sign_in_as(users(:manager))
    old_cookie = cookies[Authentication::COOKIE]
    old_session = Current.session
    patch api_admin_profile_path, params: { user: { password: "brand-new-password", current_password: PASSWORD } }, as: :json
    assert_response :ok
    assert json["csrf_token"].present?
    assert_not Session.exists?(old_session.id)

    get api_admin_leads_path, as: :json
    assert_response :ok, "новая сессия работает"

    cookies[Authentication::COOKIE] = old_cookie
    get api_admin_leads_path, as: :json
    assert_response :unauthorized, "копия старой cookie больше не действует"
  end

  test "абсолютный срок сессии — 30 дней" do
    sign_in_as(users(:manager))
    Current.session.update_columns(created_at: 31.days.ago, updated_at: 1.minute.ago)
    get api_admin_leads_path, as: :json
    assert_response :unauthorized
  end

  test "фоновый опрос не продлевает сессию" do
    sign_in_as(users(:manager))
    Current.session.update_column(:updated_at, 2.hours.ago)
    get api_admin_leads_path, params: { status: "new", per: 1 }, headers: { "X-Background-Request" => "1" }, as: :json
    assert_response :ok
    assert_in_delta 2.hours.ago, Current.session.reload.updated_at, 5

    get api_admin_leads_path, as: :json
    assert_in_delta Time.current, Current.session.reload.updated_at, 5
  end

  test "истёкшие сессии и неприкреплённые файлы убирает ежедневная задача" do
    stale = users(:manager).sessions.create!(updated_at: 20.days.ago)
    fresh = users(:manager).sessions.create!
    loose = ActiveStorage::Blob.create_and_upload!(io: StringIO.new("x"), filename: "x.txt", content_type: "text/plain")
    loose.update_column(:created_at, 2.days.ago)

    perform_enqueued_jobs { HousekeepingJob.perform_now }
    assert_not Session.exists?(stale.id)
    assert Session.exists?(fresh.id)
    assert_not ActiveStorage::Blob.exists?(loose.id)
  end

  # --- Пользователи и роли -------------------------------------------------------------------

  test "администратор меняет свой пароль только через профиль" do
    sign_in_as(users(:admin))
    patch api_admin_user_path(users(:admin)), params: { user: { password: "another-long-pass" } }, as: :json
    assert_response :unprocessable_content
    assert users(:admin).reload.authenticate(PASSWORD)
  end

  test "менеджер не видит каналы уведомлений и счётчик Метрики" do
    SiteSetting.current.update!(telegram_chat_ids: "-1001234567890", notify_emails: "boss@example.com", yandex_metrika_id: "12345678")
    sign_in_as(users(:manager))
    get api_admin_settings_path, as: :json
    assert_response :ok
    settings = json["settings"]
    %w[telegram_chat_ids notify_emails yandex_metrika_id telegram_bot_token_set].each { assert_not settings.key?(it), it }
    assert_equal "+7 (993) 605-52-10", settings["phone"]

    sign_in_as(users(:admin))
    get api_admin_settings_path, as: :json
    assert_equal "boss@example.com", json.dig("settings", "notify_emails")
  end

  test "пустое значение флага — ошибка валидации, а не 500" do
    sign_in_as(users(:admin))
    patch api_admin_settings_path, params: { settings: { price_from: nil } }, as: :json
    assert_response :unprocessable_content
    patch api_admin_user_path(users(:manager)), params: { user: { active: nil } }, as: :json
    assert_response :unprocessable_content
  end

  # --- Данные заявок -----------------------------------------------------------------------

  test "в журнал не попадает имя ни во вложенном, ни в верхнем ключе" do
    filter = ActiveSupport::ParameterFilter.new(Rails.application.config.filter_parameters)
    filtered = filter.filter("name" => "Анна", "lead" => { "name" => "Анна", "phone" => "79990000000" }, "referrer" => "https://ya.ru/?q=Анна")
    assert_equal "[FILTERED]", filtered["name"]
    assert_equal "[FILTERED]", filtered.dig("lead", "name")
    assert_equal "[FILTERED]", filtered["referrer"]
  end

  test "поля верхнего уровня не превращаются в изменение заявки" do
    sign_in_as(users(:manager))
    patch api_admin_lead_path(leads(:fresh)), params: { name: "Подмена" }, as: :json
    assert_response :bad_request
    assert_equal "Анна", leads(:fresh).reload.name
  end

  test "referrer хранится только как http(s)-адрес" do
    assert_equal "", Lead.new(referrer: "javascript:alert(1)").referrer
    assert_equal "", Lead.new(referrer: "просто текст").referrer
    assert_equal "https://yandex.ru/search/?text=репетитор", Lead.new(referrer: " https://yandex.ru/search/?text=репетитор ").referrer
  end

  test "CSV-выгрузка берёт каждое поле в кавычки" do
    leads(:fresh).update_column(:name, "x,=1+1,y")
    sign_in_as(users(:manager))
    get export_api_admin_leads_path
    line = response.body.force_encoding("UTF-8").lines.find { it.include?("x,=1+1,y") }
    assert_includes line, %("x,=1+1,y")
  end

  test "настройки сайта — ровно одна запись" do
    SiteSetting.current
    assert_raises(ActiveRecord::RecordNotUnique) { SiteSetting.insert!(SiteSetting::DEFAULTS.except(:price_included, :price_rows, :credentials, :goals, :steps, :benefits, :signup_steps)) }
  end

  # --- Админка -------------------------------------------------------------------------------

  test "оболочка админки не лежит в public и /admin/spa.html отдаёт контроллер" do
    assert_not Rails.public_path.join("admin", "spa.html").exist?, "в public/admin не должно быть оболочки"
    get "/admin/spa.html"
    assert_includes [ 200, 503 ], response.status
    assert_equal "no-store", response.headers["Cache-Control"]
  end

  test "CSP главной с Метрикой не разрешает весь yastatic.net" do
    SiteSetting.current.update!(yandex_metrika_id: "12345678")
    get root_path
    assert_no_match(/yastatic/, response.headers["Content-Security-Policy"])
  end
end
