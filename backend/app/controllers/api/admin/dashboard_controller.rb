class Api::Admin::DashboardController < Api::Admin::BaseController
  def show
    today = Time.zone.today
    daily = Lead.where(created_at: 29.days.ago.beginning_of_day..).pluck(:created_at).group_by(&:to_date).transform_values(&:size)
    render json: {
      counts: {
        new: Lead.where(status: "new").count,
        today: Lead.where(created_at: today.beginning_of_day..).count,
        week: Lead.where(created_at: 7.days.ago..).count,
        month: Lead.where(created_at: 30.days.ago..).count,
        total: Lead.count
      },
      by_status: Lead.group(:status).count,
      by_subject: Lead.where(created_at: 30.days.ago..).where.not(subject_name: "").group(:subject_name).count,
      daily: (0..29).map { |i| day = today - (29 - i); { date: day, count: daily[day] || 0 } },
      recent: Lead.recent.includes(:teacher).limit(6).map { AdminJson.lead(it) },
      checklist: checklist
    }
  end

  private
    def checklist
      site = SiteSetting.current
      teachers = Teacher.published.with_attached_photo
      [
        { key: "photos", label: "Фото всех преподавателей", done: teachers.any? && teachers.all?(&:photo?), link: "/teachers" },
        { key: "reviews", label: "Реальные отзывы вместо примеров", done: Review.published.any? && Review.published.where(example: true).none?, link: "/reviews" },
        { key: "requisites", label: "Реквизиты: ИП или самозанятый, ИНН", done: site.requisites?, link: "/settings/contacts" },
        { key: "privacy", label: "Политика конфиденциальности", done: Page.for("privacy").filled?, link: "/pages/privacy" },
        { key: "offer", label: "Договор-оферта", done: Page.for("offer").filled?, link: "/pages/offer" },
        { key: "notifications", label: "Уведомления о новых заявках", done: (site.telegram_bot_token_set? && site.chat_id_list.any?) || site.notify_email_list.any?, link: "/settings/notifications" },
        { key: "metrika", label: "Яндекс Метрика с целями", done: site.yandex_metrika_id.present?, link: "/settings/seo" }
      ]
    end
end
