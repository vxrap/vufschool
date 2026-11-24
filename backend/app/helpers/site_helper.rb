# Вывод текстов из админки на публичный сайт.
#
#   plain(text) — подстановки {phone}, {price}… и неразрывные пробелы (для атрибутов и мета-тегов);
#   rich(text)  — то же + экранирование HTML + **жирный** (или маркер в заголовке).
#
# Весь пользовательский текст экранируется до разметки — HTML из админки на сайт не попадает.
module SiteHelper
  NBSP = " "
  TOKENS = %w[phone email price group_price duration group_size].freeze
  SHORT_WORD = /(?<![[:alnum:]])([[:alpha:]]{1,2}) (?=\S)/

  def plain(text)
    typography(substitute_tokens(text)).gsub("**", "")
  end

  def rich(text, strong: :b)
    html = ERB::Util.html_escape(typography(substitute_tokens(text))).to_str
    html = html.gsub(/\*\*(.+?)\*\*/) { strong == :mark ? %(<span class="mark">#{$1}</span>) : "<b>#{$1}</b>" }
    html.html_safe # rubocop:disable Rails/OutputSafety -- текст экранирован выше
  end

  def typography(text)
    text.to_s.gsub(SHORT_WORD, "\\1#{NBSP}").gsub(" — ", "#{NBSP}— ").gsub(" – ", "#{NBSP}– ")
  end

  def substitute_tokens(text)
    text.to_s.gsub(/\{(#{TOKENS.join('|')})\}/) { token_value(Regexp.last_match(1)) }
  end

  def token_value(name)
    case name
    when "phone" then site.phone.tr(" ", NBSP)
    when "email" then site.email
    when "price" then rub(site.price_individual)
    when "group_price" then rub(site.price_group)
    when "duration" then site.lesson_duration
    when "group_size" then site.group_size
    end
  end

  def rub(amount)
    "#{number_with_delimiter(amount, delimiter: NBSP)}#{NBSP}₽"
  end

  def price_label(amount)
    site.price_from ? "от#{NBSP}#{rub(amount)}" : rub(amount)
  end

  # 1 предмет, 2 предмета, 5 предметов
  def plural(count, one, few, many)
    mod10 = count % 10
    mod100 = count % 100
    return one if mod10 == 1 && mod100 != 11
    return few if mod10.between?(2, 4) && !mod100.between?(12, 14)

    many
  end

  def count_word(count)
    %w[Ноль Один Два Три Четыре Пять Шесть Семь Восемь Девять Десять][count] || count.to_s
  end

  # «2–4» → 4: для согласования «2–4 человека», «2–5 человек»
  def last_number(text)
    text.to_s.scan(/\d+/).last.to_i
  end

  def icon(name, size: nil)
    attrs = size ? { width: size, height: size } : { class: "ico" }
    tag.svg(**attrs, "aria-hidden": "true") { tag.use(href: "#i-#{name}") }
  end

  def teacher_avatar(teacher)
    if teacher.photo?
      image_tag(teacher.photo.variant(:thumb), alt: "", width: 48, height: 48, loading: "lazy", decoding: "async")
    else
      teacher.initials
    end
  end

  def subject_list_sentence(subjects)
    names = subjects.map { it.tab_label_or_name.downcase }
    return "" if names.empty?

    sentence = names.size > 1 ? "#{names[0..-2].join(', ')} или #{names.last}" : names.first
    sentence.sub(/\A./) { it.upcase }
  end

  def yes_cell?(value)
    value.to_s.strip.casecmp?("да")
  end

  # Schema.org для поисковиков: школа, контакты, цена занятия.
  def organization_json_ld(subjects)
    same_as = [ site.telegram_url, site.vk_url, site.max_url ].compact_blank
    {
      "@context" => "https://schema.org",
      "@type" => "EducationalOrganization",
      "name" => "VUF School",
      "url" => root_url,
      "description" => plain(site.seo_description).tr(NBSP, " "),
      "telephone" => "+#{site.phone_digits}",
      "email" => site.email.presence,
      "sameAs" => same_as.presence,
      "makesOffer" => subjects.map do |subject|
        { "@type" => "Offer", "name" => "Онлайн-занятия: #{subject.name}",
          "priceSpecification" => { "@type" => "UnitPriceSpecification", "price" => site.price_individual,
                                    "priceCurrency" => "RUB", "referenceQuantity" => { "@type" => "QuantitativeValue", "value" => 1, "unitText" => "занятие" } } }
      end
    }.compact
  end

  # Данные для подбора преподавателя и формы (читаются site.js из <script type="application/json">).
  def picker_data(subjects, teachers)
    {
      subjects: subjects.to_h { |s| [ s.key, { name: s.name, teachers: s.published_teachers.map(&:id) } ] },
      teachers: teachers.to_h do |t|
        [ t.id, { short: t.short_name, initials: t.initials,
                  photo: t.photo? ? rails_storage_proxy_path(t.photo.variant(:thumb)) : nil } ]
      end,
      metrika: site.yandex_metrika_id.presence
    }
  end
end
