# Заявка с формы записи.
class Lead < ApplicationRecord
  STATUSES = {
    "new" => "Новая",
    "in_progress" => "В работе",
    "trial" => "Пробное занятие",
    "enrolled" => "Учится",
    "declined" => "Отказ",
    "spam" => "Спам"
  }.freeze
  GOALS = {
    "grades" => "Подтянуть оценки",
    "new" => "Разобраться в новом предмете",
    "oge" => "Подготовка к ОГЭ",
    "olymp" => "Олимпиады"
  }.freeze
  FORMATS = { "individual" => "Индивидуально", "group" => "Мини-группа" }.freeze
  CONTACT_METHODS = { "call" => "Позвонить", "messenger" => "Написать в мессенджер" }.freeze
  GRADES = (5..9)
  UTM_KEYS = %w[utm_source utm_medium utm_campaign utm_content utm_term].freeze
  # Поля, которые менеджер может поправить в карточке заявки.
  EDITABLE = %w[grade subject_id goal lesson_format name phone contact_method status teacher_id trial_at].freeze

  belongs_to :subject, optional: true
  belongs_to :teacher, optional: true
  has_many :events, -> { order(:created_at, :id) }, class_name: "LeadEvent", dependent: :delete_all

  normalizes :name, with: ->(n) { n.squish }
  normalizes :phone, with: ->(p) { Lead.normalize_phone(p) }
  # Только адрес http(s): остальное (javascript:, произвольный текст) не храним.
  normalizes :referrer, with: ->(r) { (ref = r.to_s.strip).match?(%r{\Ahttps?://\S+\z}i) ? ref.truncate(500, omission: "") : "" }
  normalizes :utm, with: ->(utm) {
    utm = utm.to_unsafe_h if utm.respond_to?(:to_unsafe_h)
    utm.is_a?(Hash) ? utm.slice(*UTM_KEYS).transform_values { it.to_s.strip.truncate(120, omission: "") }.compact_blank : {}
  }

  before_validation :snapshot_subject_name

  validates :grade, inclusion: { in: GRADES }, allow_nil: true
  validates :goal, inclusion: { in: GOALS.keys }, allow_nil: true
  validates :lesson_format, inclusion: { in: FORMATS.keys }, allow_nil: true
  validates :contact_method, inclusion: { in: CONTACT_METHODS.keys }
  validates :status, inclusion: { in: STATUSES.keys }
  validates :name, presence: true, length: { maximum: 80 }
  validates :phone, format: { with: /\A7\d{10}\z/, message: :phone_format }
  validates :consent_at, presence: true
  validates :subject_name, length: { maximum: 60 }
  validates :subject, presence: true, if: :subject_id?
  validates :teacher, presence: true, if: :teacher_id?
  # Публичная форма: класс и предмет обязательны (в админке заявку можно сохранить и без них).
  validates :grade, presence: true, on: :public_form
  validates :subject, presence: true, on: :public_form

  scope :recent, -> { order(created_at: :desc, id: :desc) }

  def self.normalize_phone(raw)
    digits = raw.to_s.gsub(/\D/, "")
    digits = "7#{digits[1..]}" if digits.length == 11 && digits.start_with?("8")
    digits = "7#{digits}" if digits.length == 10
    digits
  end

  # 79936055210 → +7 (993) 605-52-10
  def phone_display
    return phone unless phone.to_s.match?(/\A7\d{10}\z/)

    "+7 (#{phone[1, 3]}) #{phone[4, 3]}-#{phone[7, 2]}-#{phone[9, 2]}"
  end

  def status_label = STATUSES[status]
  def goal_label = GOALS[goal]
  def format_label = FORMATS[lesson_format]
  def contact_method_label = CONTACT_METHODS[contact_method]

  # Обновление из админки: изменения пишутся в ленту заявки одной транзакцией.
  def apply_changes!(attributes, by:)
    transaction do
      assign_attributes(attributes.slice(*EDITABLE))
      changes = changes_to_save.except("updated_at", "subject_name")
      save!
      record_changes(changes, by)
    end
  end

  def add_note!(text, by:)
    events.create!(kind: "note", body: text.to_s.strip, user: by)
  end

  private
    def snapshot_subject_name
      self.subject_name = subject.name if subject && (subject_id_changed? || subject_name.blank?)
    end

    def record_changes(changes, user)
      return if changes.empty?

      if (pair = changes.delete("status"))
        events.create!(kind: "status", user: user, data: { from: pair[0], to: pair[1] })
      end
      if (pair = changes.delete("teacher_id"))
        names = Teacher.where(id: pair.compact).pluck(:id, :name).to_h
        events.create!(kind: "teacher", user: user, data: { from: names[pair[0]], to: names[pair[1]] })
      end
      if (pair = changes.delete("trial_at"))
        events.create!(kind: "trial", user: user, data: { from: pair[0]&.iso8601, to: pair[1]&.iso8601 })
      end
      events.create!(kind: "edit", user: user, data: { fields: changes.keys }) if changes.any?
    end
end
