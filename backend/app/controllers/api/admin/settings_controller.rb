class Api::Admin::SettingsController < Api::Admin::BaseController
  # Только администратор меняет каналы уведомлений и счётчик аналитики.
  ADMIN_ONLY = SiteSetting::ADMIN_ONLY_FIELDS
  LIST_FIELDS = {
    price_included: [], signup_steps: [],
    price_rows: %i[label individual group], credentials: %i[title caption], goals: %i[tag title text goal],
    steps: %i[title text], benefits: %i[icon title text]
  }.freeze
  SCALAR_FIELDS = (SiteSetting::DEFAULTS.keys - LIST_FIELDS.keys).freeze

  before_action :require_admin!, only: :test_notification

  def show
    render json: { settings: AdminJson.settings(SiteSetting.current, admin: current_user.admin?) }
  end

  def update
    settings = SiteSetting.current
    attributes = settings_params
    if current_user.admin?
      token = params.dig(:settings, :telegram_bot_token).to_s.strip
      attributes[:telegram_bot_token] = token if token.present?
      attributes[:telegram_bot_token] = nil if ActiveModel::Type::Boolean.new.cast(params.dig(:settings, :clear_telegram_bot_token))
    end
    settings.update!(attributes)
    render json: { settings: AdminJson.settings(settings, admin: current_user.admin?) }
  end

  def test_notification
    results = LeadNotifier.test_telegram(SiteSetting.current)
    render json: { results: results, ok: results.all? { it[:ok] } }
  end

  private
    def settings_params
      allowed = SCALAR_FIELDS - (current_user.admin? ? [] : ADMIN_ONLY)
      list_specs = LIST_FIELDS.map { |field, keys| { field => keys } }
      params.require(:settings).permit(*allowed, *list_specs)
    end
end
