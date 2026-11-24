require "active_support/core_ext/integer/time"

Rails.application.configure do
  # Settings specified here will take precedence over those in config/application.rb.

  # Code is not reloaded between requests.
  config.enable_reloading = false

  # Eager load code on boot for better performance and memory savings (ignored by Rake tasks).
  config.eager_load = true

  # Full error reports are disabled.
  config.consider_all_requests_local = false

  # Turn on fragment caching in view templates.
  config.action_controller.perform_caching = true

  # Cache assets for far-future expiry since they are all digest stamped.
  config.public_file_server.headers = { "cache-control" => "public, max-age=#{1.year.to_i}" }

  # Enable serving of images, stylesheets, and JavaScripts from an asset server.
  # config.asset_host = "http://assets.example.com"

  # Store uploaded files on the local file system (see config/storage.yml for options).
  config.active_storage.service = :local

  # Assume all access to the app is happening through a SSL-terminating reverse proxy.
  config.assume_ssl = true

  # Force all access to the app over SSL, use Strict-Transport-Security, and use secure cookies.
  # С assume_ssl приложение не перенаправляет http → https само: это делает TLS-прокси перед контейнером
  # (README, раздел «Продакшен»), а порт контейнера не должен быть доступен в обход прокси.
  config.force_ssl = true

  # Чьим X-Forwarded-For верить при вычислении request.remote_ip (лимиты по адресу, журнал входов).
  # Rails всегда доверяет loopback и частным сетям; TRUSTED_PROXIES добавляет к ним публичные адреса
  # или подсети CDN и балансировщиков через запятую, например 203.0.113.10,198.51.100.0/24.
  # Прокси обязан перезаписывать или дописывать X-Forwarded-For реальным адресом клиента (см. README).
  if ENV["TRUSTED_PROXIES"].present?
    config.action_dispatch.trusted_proxies =
      ActionDispatch::RemoteIp::TRUSTED_PROXIES + ENV["TRUSTED_PROXIES"].split(",").map { IPAddr.new(it.strip) }
  end

  # Skip http-to-https redirect for the default health check endpoint.
  # config.ssl_options = { redirect: { exclude: ->(request) { request.path == "/up" } } }

  # Log to STDOUT with the current request id as a default log tag.
  config.log_tags = [ :request_id ]
  config.logger   = ActiveSupport::TaggedLogging.logger(STDOUT)

  # Change to "debug" to log everything (including potentially personally-identifiable information!).
  config.log_level = ENV.fetch("RAILS_LOG_LEVEL", "info")

  # Prevent health checks from clogging up the logs.
  config.silence_healthcheck_path = "/up"

  # Don't log any deprecations.
  config.active_support.report_deprecations = false

  # Replace the default in-process memory cache store with a durable alternative.
  config.cache_store = :solid_cache_store

  # Replace the default in-process and non-durable queuing backend for Active Job.
  config.active_job.queue_adapter = :solid_queue
  config.solid_queue.connects_to = { database: { writing: :queue } }

  # Ignore bad email addresses and do not raise email delivery errors.
  # Set this to true and configure the email server for immediate delivery to raise delivery errors.
  # config.action_mailer.raise_delivery_errors = false

  # Set host to be used by links generated in mailer templates.
  config.action_mailer.default_url_options = { host: URI(ENV.fetch("APP_HOST", "https://example.com")).host }

  # Почта для уведомлений о заявках (необязательно): SMTP_ADDRESS, SMTP_PORT, SMTP_USERNAME, SMTP_PASSWORD.
  # Шифрование обязательно: порт 465 — TLS сразу, остальные — STARTTLS без отката на открытый текст,
  # сертификат сервера проверяется. Иначе пароль SMTP и данные заявок могли бы уйти открытым текстом.
  if ENV["SMTP_ADDRESS"].present?
    smtp_port = ENV.fetch("SMTP_PORT", 587).to_i
    config.action_mailer.delivery_method = :smtp
    config.action_mailer.smtp_settings = {
      address: ENV["SMTP_ADDRESS"],
      port: smtp_port,
      user_name: ENV["SMTP_USERNAME"],
      password: ENV["SMTP_PASSWORD"],
      authentication: :plain,
      openssl_verify_mode: "peer"
    }.merge(smtp_port == 465 ? { tls: true } : { enable_starttls: :always })
  end

  # Enable locale fallbacks for I18n (makes lookups for any locale fall back to
  # the I18n.default_locale when a translation cannot be found).
  config.i18n.fallbacks = true

  # Do not dump schema after migrations.
  config.active_record.dump_schema_after_migration = false

  # Only use :id for inspections in production.
  config.active_record.attributes_for_inspect = [ :id ]

  # Enable DNS rebinding protection and other `Host` header attacks.
  # Защита от подмены заголовка Host (DNS rebinding): APP_HOSTS=vufschool.ru,www.vufschool.ru.
  # Обязательна: без неё ссылки в robots.txt, sitemap и canonical строились бы из заголовка запроса.
  # Исключение — сборка образа (assets:precompile с SECRET_KEY_BASE_DUMMY), где сервер не запускается.
  if ENV["APP_HOSTS"].present?
    config.hosts = ENV["APP_HOSTS"].split(",").map(&:strip)
    config.host_authorization = { exclude: ->(request) { request.path == "/up" } }
  elsif ENV["SECRET_KEY_BASE_DUMMY"].blank?
    raise "APP_HOSTS не задан: укажите домены сайта через запятую (см. .env.example)"
  end
end
