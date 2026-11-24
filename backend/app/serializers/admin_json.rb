# JSON для админки. Пути к фото — через прокси Active Storage.
module AdminJson
  extend self

  def url_helpers
    Rails.application.routes.url_helpers
  end

  def photo_urls(teacher)
    return nil unless teacher.photo.attached?

    {
      card: url_helpers.rails_storage_proxy_path(teacher.photo.variant(:card), only_path: true),
      thumb: url_helpers.rails_storage_proxy_path(teacher.photo.variant(:thumb), only_path: true),
      original: url_helpers.rails_storage_proxy_path(teacher.photo, only_path: true)
    }
  end

  def user(user)
    user.slice(:id, :email_address, :name, :role, :active, :last_sign_in_at, :created_at)
  end

  def teacher(teacher)
    teacher.slice(:id, :name, :short_name, :initials, :highlights, :details_label, :details, :position, :published, :updated_at)
           .merge(subject_ids: teacher.subjects.map(&:id), photo: photo_urls(teacher))
  end

  def subject(subject)
    subject.slice(:id, :key, :name, :tab_label, :accusative, :school_note, :topics, :position, :published, :updated_at)
           .merge(teacher_ids: subject.teachers.map(&:id))
  end

  def review(review)
    review.slice(:id, :author_name, :author_caption, :body, :rating, :example, :position, :published, :updated_at)
  end

  def faq_item(item)
    item.slice(:id, :question, :answer, :position, :published, :updated_at)
  end

  def page(page)
    page.slice(:slug, :title, :body, :updated_at).merge(filled: page.filled?, url: "/#{page.slug}")
  end

  def lead(lead, events: false)
    json = lead.slice(:id, :grade, :subject_id, :subject_name, :goal, :lesson_format, :name, :phone, :contact_method,
                      :status, :teacher_id, :trial_at, :consent_at, :utm, :referrer, :created_at, :updated_at)
    json.merge!(phone_display: lead.phone_display, teacher_name: lead.teacher&.name)
    json[:events] = lead.events.map { lead_event(it) } if events
    json
  end

  def lead_event(event)
    event.slice(:id, :kind, :body, :data, :created_at).merge(user_name: event.user&.name)
  end

  SETTINGS_FIELDS = (SiteSetting::DEFAULTS.keys - [ :telegram_bot_token ]).freeze

  # Менеджер не получает каналов уведомлений и счётчика аналитики (их видит и меняет только администратор).
  def settings(settings, admin:)
    json = settings.slice(*SETTINGS_FIELDS).merge(updated_at: settings.updated_at)
    return json.except(*SiteSetting::ADMIN_ONLY_FIELDS.map(&:to_s)) unless admin

    json.merge(
      telegram_bot_token_set: settings.telegram_bot_token.present?,
      telegram_bot_token_from_env: ENV["TELEGRAM_BOT_TOKEN"].present?
    )
  end
end
