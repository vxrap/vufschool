# Уведомление о новой заявке: Telegram-бот и/или письмо, если настроены.
class LeadNotifier
  def self.admin_lead_url(lead)
    "#{ENV.fetch('APP_HOST', 'http://localhost:3000').chomp('/')}/admin/leads/#{lead.id}"
  end

  # Тестовое сообщение из админки. Возвращает [{ chat_id:, ok:, error: }].
  def self.test_telegram(settings)
    token = settings.effective_telegram_bot_token
    return [ { chat_id: nil, ok: false, error: "Не указан токен бота" } ] if token.blank?
    return [ { chat_id: nil, ok: false, error: "Не указан chat id" } ] if settings.chat_id_list.empty?

    client = TelegramClient.new(token)
    settings.chat_id_list.map do |chat_id|
      client.send_message(chat_id, "Тестовое сообщение с сайта VUF School: уведомления о заявках работают.")
      { chat_id: chat_id, ok: true }
    rescue TelegramClient::Error => e
      { chat_id: chat_id, ok: false, error: e.message }
    end
  end

  def initialize(lead, settings: SiteSetting.current)
    @lead = lead
    @settings = settings
  end

  def deliver
    deliver_telegram
    deliver_email
  end

  def message
    lines = [ "Новая заявка №#{@lead.id}", "", "#{@lead.name}, #{@lead.phone_display}", "Как связаться: #{@lead.contact_method_label}" ]
    lines << "Класс: #{@lead.grade}" if @lead.grade
    lines << "Предмет: #{@lead.subject_name}" if @lead.subject_name.present?
    lines << "Цель: #{@lead.goal_label}" if @lead.goal
    lines << "Формат: #{@lead.format_label}" if @lead.lesson_format
    lines += [ "", self.class.admin_lead_url(@lead) ]
    lines.join("\n")
  end

  private
    def deliver_telegram
      token = @settings.effective_telegram_bot_token
      return if token.blank? || @settings.chat_id_list.empty?

      client = TelegramClient.new(token)
      @settings.chat_id_list.each do |chat_id|
        client.send_message(chat_id, message)
      rescue TelegramClient::Error => e
        Rails.logger.warn("[LeadNotifier] Telegram chat #{chat_id}: #{e.message}")
      end
    end

    def deliver_email
      recipients = @settings.notify_email_list
      return if recipients.empty? || !self.class.mail_enabled?

      LeadMailer.new_lead(@lead, recipients).deliver_now
    rescue StandardError => e
      Rails.logger.warn("[LeadNotifier] email: #{e.class}: #{e.message}")
    end

    def self.mail_enabled?
      !Rails.env.production? || ENV["SMTP_ADDRESS"].present?
    end
end
