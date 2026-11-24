# JSON API. CSRF-защита включена (ActionController::Base): клиент присылает X-CSRF-Token.
class Api::BaseController < ActionController::Base
  protect_from_forgery with: :exception
  # Параметры принимаются только во вложенном виде ({ lead: { … } }): без автоматической обёртки
  # тело с полями верхнего уровня не превращается в изменение записи.
  wrap_parameters false

  rescue_from ActiveRecord::RecordNotFound, with: -> { render_error(:not_found, "Не найдено") }
  rescue_from ActionController::ParameterMissing, with: ->(e) { render_error(:bad_request, "Не хватает данных: #{e.param}") }
  rescue_from ActionController::InvalidAuthenticityToken, with: -> { render_error(:unprocessable_content, "Сессия устарела, обновите страницу", code: "csrf") }
  rescue_from ActiveRecord::RecordInvalid, with: ->(e) { render_validation_errors(e.record) }
  rescue_from ActiveRecord::InvalidForeignKey, with: -> { render_error(:unprocessable_content, "Связанная запись не найдена") }

  private
    def render_error(status, message, code: nil, **extra)
      render json: { error: message, code: code, **extra }.compact, status: status
    end

    def render_validation_errors(record)
      render json: {
        error: record.errors.full_messages.first || "Проверьте данные",
        errors: record.errors.to_hash
      }, status: :unprocessable_content
    end

    def rate_limited
      render_error(:too_many_requests, "Слишком много попыток. Подождите несколько минут и попробуйте снова.")
    end

    # Ключ для лимитов по адресу клиента: IPv4 целиком, IPv6 — по сети /64
    # (у одного абонента обычно целая /64, и иначе каждый адрес считался бы новым клиентом).
    def client_ip_bucket
      ip = IPAddr.new(request.remote_ip.to_s)
      ip.ipv6? && !ip.ipv4_mapped? ? "#{ip.mask(64)}/64" : ip.to_s
    rescue IPAddr::InvalidAddressError
      request.remote_ip.to_s
    end
end
