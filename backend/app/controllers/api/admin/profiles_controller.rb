class Api::Admin::ProfilesController < Api::Admin::BaseController
  rate_limit to: 10, within: 10.minutes, only: :update, with: :rate_limited, name: "profile-update", by: -> { current_user&.id }

  def show
    render json: { user: AdminJson.user(current_user) }
  end

  def update
    user = current_user
    attributes = params.require(:user).permit(:name, :password)

    if attributes[:password].present?
      unless user.authenticate(params.dig(:user, :current_password).to_s)
        return render_error(:unprocessable_content, "Текущий пароль указан неверно", errors: { current_password: [ "указан неверно" ] })
      end
    else
      attributes.delete(:password)
    end

    user.update!(attributes)
    if user.saved_change_to_password_digest?
      # После смены пароля все прежние сессии, включая текущую, недействительны: этому устройству — новая.
      user.sessions.destroy_all
      start_new_session_for(user)
    end
    render json: { user: AdminJson.user(user), csrf_token: form_authenticity_token }
  end
end
