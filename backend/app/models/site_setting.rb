# Настройки и тексты сайта — одна запись на весь сайт (SiteSetting.current).
class SiteSetting < ApplicationRecord
  include ListAttributes

  BENEFIT_ICONS = %w[folder chat cal screen users check star].freeze
  # Каналы уведомлений и счётчик аналитики видит и меняет только администратор.
  ADMIN_ONLY_FIELDS = %i[telegram_chat_ids notify_emails yandex_metrika_id].freeze

  DEFAULTS = {
    phone: "+7 (993) 605-52-10",
    phone_note: "звонок или любой мессенджер",
    telegram_url: "https://t.me/+79936055210",
    max_url: "",
    vk_url: "",
    email: "vufschool@mail.ru",
    legal_name: "",
    inn: "",
    ogrn: "",
    price_individual: 1500,
    price_group: 1500,
    price_from: true,
    lesson_duration: "55–60 минут",
    group_size: "2–4",
    price_included: [ "Домашние задания и проверка", "Материалы в личном кабинете", "Школьная программа и ОГЭ" ],
    price_rows: [
      { "label" => "Подходит, если", "individual" => "Нужно закрыть пробелы и идти в своём темпе", "group" => "Хочется заниматься с другом или одноклассником" },
      { "label" => "План занятий", "individual" => "Под ученика и требования школы", "group" => "Под общую цель группы" },
      { "label" => "Домашние задания", "individual" => "да", "group" => "да" }
    ],
    price_note: "Пакеты занятий обсуждаем при записи. Точную стоимость подскажем по телефону {phone}.",
    hero_eyebrow: "Онлайн-занятия для 5–9 классов",
    hero_title: "Подтянем оценки и подготовим к **ОГЭ**",
    hero_lead: "Математика, физика, химия, информатика, русский и английский. Ведут победители и призёры олимпиад ВсОШ и МФТИ — объясняют так, чтобы ребёнку стало понятно.",
    picker_title: "Подберём преподавателя за минуту",
    platforms: "Zoom или Яндекс Телемост",
    credentials: [
      { "title" => "Победитель регионального этапа ВсОШ по математике", "caption" => "Артём Филимонов" },
      { "title" => "1 место на выездной физ-мат олимпиаде МФТИ", "caption" => "Артём Усов, физика" },
      { "title" => "5 лет занятий с учениками 5–9 классов", "caption" => "Артём Филимонов" },
      { "title" => "Золотая медаль и средний балл 5.0 в МАИ", "caption" => "Артём Усов" }
    ],
    goals: [
      { "tag" => "5–9 класс", "title" => "Появились пробелы и тройки", "text" => "Находим темы, где ребёнок «поплыл», и закрываем их по порядку — по школьной программе и требованиям учителя.", "goal" => "grades" },
      { "tag" => "7–8 класс", "title" => "Начались физика и химия", "text" => "Физика появляется в 7 классе, химия — в 8-м. Помогаем спокойно войти в новый предмет с первых тем.", "goal" => "new" },
      { "tag" => "9 класс", "title" => "Впереди ОГЭ", "text" => "Разбираем формат экзамена и типовые задания, отрабатываем слабые темы и тренируемся на вариантах.", "goal" => "oge" },
      { "tag" => "Математика · информатика", "title" => "Хочется сильнее школы", "text" => "Олимпиадные задачи с победителем регионального этапа ВсОШ: для тех, кому на уроках скучно.", "goal" => "olymp" }
    ],
    steps: [
      { "title" => "Заявка", "text" => "На сайте, в Telegram или по телефону — как удобнее." },
      { "title" => "Обсуждение", "text" => "Уточняем предмет, класс, цель и удобное время." },
      { "title" => "Первое занятие", "text" => "Знакомство с преподавателем и форматом: ребёнок пробует, вы решаете." },
      { "title" => "Регулярные уроки", "text" => "Занятия по расписанию, домашние задания и обратная связь." }
    ],
    benefits: [
      { "icon" => "folder", "title" => "Личный кабинет", "text" => "Материалы занятий и домашние задания в одном месте" },
      { "icon" => "chat", "title" => "Обратная связь", "text" => "Преподаватель рассказывает, что получается и над чем работать" },
      { "icon" => "cal", "title" => "Удобное время", "text" => "Расписание согласуем заранее, под школу и кружки" },
      { "icon" => "screen", "title" => "Без поездок", "text" => "Zoom или Яндекс Телемост, нужен компьютер или планшет" }
    ],
    signup_title: "Запишитесь на первое занятие",
    signup_text: "Три коротких шага — и мы свяжемся удобным для вас способом.",
    signup_steps: [ "Свяжемся, уточним задачу и время", "Подберём преподавателя под предмет и класс", "Проведём первое занятие-знакомство" ],
    footer_text: "Онлайн-занятия для 5–9 классов: математика, физика, химия, информатика, русский и английский язык.",
    seo_title: "VUF School — онлайн-занятия для 5–9 классов",
    seo_description: "Математика, физика, химия, информатика, русский и английский для 5–9 классов. Подготовка к ОГЭ и олимпиадам с победителями и призёрами ВсОШ и олимпиад МФТИ. Занятия 1:1 и в мини-группах онлайн.",
    yandex_metrika_id: "",
    telegram_chat_ids: "",
    notify_emails: ""
  }.freeze

  encrypts :telegram_bot_token

  string_list :price_included, :signup_steps
  object_list :price_rows, keys: %w[label individual group]
  object_list :credentials, keys: %w[title caption]
  object_list :goals, keys: %w[tag title text goal]
  object_list :steps, keys: %w[title text]
  object_list :benefits, keys: %w[icon title text]

  normalizes :phone, :phone_note, :email, :legal_name, :inn, :ogrn, :lesson_duration, :group_size,
             :hero_eyebrow, :hero_title, :picker_title, :platforms, :signup_title, :seo_title,
             :yandex_metrika_id, :telegram_chat_ids, :notify_emails, :telegram_url, :max_url, :vk_url,
             with: ->(v) { v.to_s.squish }
  normalizes :hero_lead, :price_note, :signup_text, :footer_text, :seo_description, with: ->(v) { v.to_s.strip }
  normalizes :telegram_bot_token, with: ->(v) { v.to_s.strip.presence }

  validates :phone, presence: true, length: { maximum: 30 }, format: { with: /\A[+\d\s()\-]+\z/ }
  validate :phone_has_enough_digits
  validates :telegram_url, :max_url, :vk_url, https_url: true, length: { maximum: 200 }
  validates :email, length: { maximum: 254 }, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_blank: true
  validates :inn, format: { with: /\A(\d{10}|\d{12})\z/ }, allow_blank: true
  validates :ogrn, format: { with: /\A(\d{13}|\d{15})\z/ }, allow_blank: true
  validates :legal_name, :phone_note, length: { maximum: 150 }
  validates :price_individual, :price_group, numericality: { only_integer: true, in: 0..1_000_000 }
  validates :price_from, inclusion: { in: [ true, false ] }
  validates :lesson_duration, :group_size, :platforms, length: { maximum: 60 }
  validates :hero_eyebrow, :picker_title, :signup_title, length: { maximum: 120 }
  validates :hero_title, presence: true, length: { maximum: 140 }
  validates :hero_lead, :signup_text, :footer_text, :price_note, length: { maximum: 600 }
  validates :seo_title, length: { maximum: 120 }
  validates :seo_description, length: { maximum: 300 }
  validates :yandex_metrika_id, format: { with: /\A\d{4,12}\z/ }, allow_blank: true
  validates :telegram_bot_token, format: { with: /\A\d{5,15}:[A-Za-z0-9_-]{30,50}\z/ }, allow_nil: true
  validate :chat_ids_format, :notify_emails_format

  validates :price_included, string_list: { max_items: 6, max_length: 80 }
  validates :signup_steps, string_list: { max_items: 5, max_length: 120 }
  validates :price_rows, object_list: { max_items: 8, lengths: { "label" => 60, "individual" => 160, "group" => 160 }, required: %w[label] }
  validates :credentials, object_list: { max_items: 8, lengths: { "title" => 120, "caption" => 80 }, required: %w[title] }
  validates :goals, object_list: { max_items: 8, lengths: { "tag" => 40, "title" => 80, "text" => 300 }, required: %w[title],
                                   allowed: { "goal" => Lead::GOALS.keys + [ "" ] } }
  validates :steps, object_list: { max_items: 6, lengths: { "title" => 60, "text" => 200 }, required: %w[title] }
  validates :benefits, object_list: { max_items: 6, lengths: { "title" => 60, "text" => 200 }, required: %w[title],
                                      allowed: { "icon" => BENEFIT_ICONS } }

  def self.current
    first || create!(DEFAULTS)
  rescue ActiveRecord::RecordNotUnique
    first!
  end

  def phone_digits
    digits = phone.gsub(/\D/, "")
    digits.length == 11 && digits.start_with?("8") ? "7#{digits[1..]}" : digits
  end

  def phone_href
    "tel:+#{phone_digits}"
  end

  def telegram_bot_token_set?
    telegram_bot_token.present? || ENV["TELEGRAM_BOT_TOKEN"].present?
  end

  def effective_telegram_bot_token
    ENV["TELEGRAM_BOT_TOKEN"].presence || telegram_bot_token
  end

  def chat_id_list
    telegram_chat_ids.split(/[\s,;]+/).compact_blank
  end

  def notify_email_list
    notify_emails.split(/[\s,;]+/).compact_blank
  end

  def requisites?
    legal_name.present? && inn.present?
  end

  private
    def phone_has_enough_digits
      errors.add(:phone, :invalid) unless phone_digits.length.between?(10, 15)
    end

    def chat_ids_format
      bad = chat_id_list.reject { it.match?(/\A(-?\d{3,20}|@[A-Za-z][A-Za-z0-9_]{4,31})\z/) }
      errors.add(:telegram_chat_ids, :invalid_list, items: bad.join(", ")) if bad.any?
      errors.add(:telegram_chat_ids, :too_many_items, count: 5) if chat_id_list.size > 5
    end

    def notify_emails_format
      bad = notify_email_list.reject { it.match?(URI::MailTo::EMAIL_REGEXP) }
      errors.add(:notify_emails, :invalid_list, items: bad.join(", ")) if bad.any?
      errors.add(:notify_emails, :too_many_items, count: 5) if notify_email_list.size > 5
    end
end
