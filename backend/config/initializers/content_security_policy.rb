# Строгая CSP для сайта и админки: только свои скрипты, стили, шрифты и картинки.
# Инлайновых скриптов нет; данные для JS страницы лежат в <script type="application/json">.
# Яндекс Метрика добавляется к политике в HomeController, только если указан номер счётчика.
Rails.application.configure do
  config.content_security_policy do |policy|
    policy.default_src :self
    policy.base_uri :self
    policy.connect_src :self
    policy.font_src :self
    policy.form_action :self
    policy.frame_ancestors :none
    policy.img_src :self, :data, :blob
    policy.manifest_src :self
    policy.media_src :self
    policy.object_src :none
    policy.script_src :self
    policy.style_src :self
    policy.worker_src :self
  end

  config.content_security_policy_nonce_generator = ->(_request) { SecureRandom.base64(16) }
  config.content_security_policy_nonce_directives = %w[script-src]
end
