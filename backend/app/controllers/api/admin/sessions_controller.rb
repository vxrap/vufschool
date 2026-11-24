class Api::Admin::SessionsController < Api::Admin::BaseController
  # Устройства, где сотрудник уже успешно входил. На них не действует предохранитель LoginThrottle,
  # поэтому распределённый перебор с чужих адресов не закрывает вход владельцу аккаунта.
  # Cookie зашифрована (внутри — только хэши почт) и в production имеет префикс __Host-.
  DEVICE_COOKIE = Rails.env.production? ? "__Host-vuf_device" : "vuf_device"
  DEVICE_MEMORY = 5 # сколько разных сотрудников помнит одно устройство

  allow_unauthenticated_access
  # Лимиты не позволяют чужому клиенту исчерпать бюджет владельца аккаунта: считаются по адресу
  # и по паре «почта + адрес». Распределённый перебор ограничивает LoginThrottle.
  rate_limit to: 10, within: 3.minutes, only: :create, with: :rate_limited, name: "login-by-ip",
             by: -> { client_ip_bucket }
  rate_limit to: 6, within: 15.minutes, only: :create, with: :rate_limited, name: "login-by-email-and-ip",
             by: -> { "#{LoginThrottle.digest(params[:email_address])}|#{client_ip_bucket}" }

  def show
    render json: { user: authenticated? ? AdminJson.user(current_user) : nil, csrf_token: form_authenticity_token }
  end

  def create
    email = params[:email_address].to_s
    return rate_limited if LoginThrottle.blocked?(email) && !known_device?(email)

    user = User.authenticate_by(email_address: email, password: params[:password].to_s)
    if user&.active?
      LoginThrottle.reset(email)
      start_new_session_for(user)
      remember_device(email)
      render json: { user: AdminJson.user(user), csrf_token: form_authenticity_token }, status: :created
    else
      LoginThrottle.record_failure(email)
      render_error(:unauthorized, "Неверная почта или пароль")
    end
  end

  def destroy
    terminate_session if authenticated?
    render json: { user: nil, csrf_token: form_authenticity_token }
  end

  private
    def known_device?(email)
      device_digests.include?(LoginThrottle.digest(email))
    end

    def remember_device(email)
      digests = ([ LoginThrottle.digest(email) ] + device_digests).uniq.first(DEVICE_MEMORY)
      cookies.encrypted[DEVICE_COOKIE] = {
        value: digests, httponly: true, same_site: :lax, path: "/",
        secure: Rails.env.production?, expires: 1.year.from_now
      }
    end

    def device_digests
      Array(cookies.encrypted[DEVICE_COOKIE]).grep(String)
    end
end
