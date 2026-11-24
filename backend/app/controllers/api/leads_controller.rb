# Публичная форма записи → заявка.
# Защита: CSRF, rate limit по IP, ловушка для ботов (поле website), подписанный токен формы с временем.
class Api::LeadsController < Api::BaseController
  rate_limit to: 5, within: 10.minutes, only: :create, with: :rate_limited, name: "leads-by-ip",
             by: -> { client_ip_bucket }

  def create
    return render_accepted if params[:website].present? # ловушка: людям поле не видно

    case FormToken.check(params[:form_token])
    when :too_fast then return render_accepted
    when :invalid then return render_error(:unprocessable_content, "Форма устарела — обновите страницу и отправьте ещё раз.", code: "form_token")
    end

    lead = Lead.new(lead_params)
    lead.subject = Subject.published.find_by(key: params.dig(:lead, :subject).to_s)
    lead.consent_at = Time.current if ActiveModel::Type::Boolean.new.cast(params.dig(:lead, :consent))
    lead.utm = params[:utm].respond_to?(:permit) ? params[:utm].permit(*Lead::UTM_KEYS).to_h : {}
    lead.referrer = params[:referrer].to_s

    if lead.save(context: :public_form)
      lead.events.create!(kind: "created")
      LeadNotificationJob.perform_later(lead)
      render_accepted
    else
      render_validation_errors(lead)
    end
  end

  private
    def lead_params
      params.require(:lead).permit(:grade, :goal, :lesson_format, :name, :phone, :contact_method)
    end

    # Боту отвечаем так же, как человеку, — чтобы он не подбирал обход.
    def render_accepted
      render json: { ok: true }, status: :created
    end
end
