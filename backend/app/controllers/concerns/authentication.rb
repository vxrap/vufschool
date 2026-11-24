# Сессии админки: подписанная httpOnly-cookie с id серверной сессии.
# Сессия истекает после Session::IDLE_TIMEOUT без активности, не позже Session::ABSOLUTE_TIMEOUT
# после входа и сразу — при деактивации пользователя. Фоновые запросы SPA (опрос новых заявок)
# сессию не продлевают.
module Authentication
  extend ActiveSupport::Concern

  # В production имя с префиксом __Host-: браузер примет такую cookie только с Secure, Path=/ и без Domain,
  # поэтому поддомен не сможет подложить свою.
  COOKIE = Rails.env.production? ? "__Host-vuf_admin" : "vuf_admin"
  BACKGROUND_HEADER = "X-Background-Request"

  included do
    before_action :require_authentication
  end

  class_methods do
    def allow_unauthenticated_access(**options)
      skip_before_action :require_authentication, **options
    end
  end

  private
    def authenticated?
      resume_session.present?
    end

    def current_user
      Current.session&.user
    end

    def require_authentication
      resume_session || render_error(:unauthorized, "Нужно войти в админку")
    end

    def resume_session
      Current.session ||= find_session_by_cookie
    end

    def find_session_by_cookie
      id = cookies.signed[COOKIE]
      return unless id

      session = Session.includes(:user).find_by(id: id)
      if session.nil? || session.expired? || !session.user.active?
        session&.destroy
        cookies.delete(COOKIE)
        return
      end

      write_session_cookie(session) if !background_request? && session.touch_if_stale
      session
    end

    def background_request?
      request.headers[BACKGROUND_HEADER] == "1"
    end

    def start_new_session_for(user)
      # Прежняя сессия этого браузера (вход поверх неё или под другим пользователем) больше не нужна.
      previous_id = cookies.signed[COOKIE]
      Session.where(id: previous_id).destroy_all if previous_id
      reset_session # новая Rails-сессия и CSRF-токен: защита от фиксации сессии
      user.update_column(:last_sign_in_at, Time.current)
      user.sessions.create!(user_agent: request.user_agent.to_s.first(255), ip_address: request.remote_ip).tap do |session|
        Current.session = session
        write_session_cookie(session)
      end
    end

    def write_session_cookie(session)
      cookies.signed[COOKIE] = {
        value: session.id, httponly: true, same_site: :lax, path: "/",
        secure: Rails.env.production?, expires: Session::IDLE_TIMEOUT.from_now
      }
    end

    def terminate_session
      Current.session&.destroy
      Current.session = nil
      cookies.delete(COOKIE)
      reset_session
    end
end
