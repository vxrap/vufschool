# Markdown юридических страниц → безопасный HTML.
# Redcarpet вырезает любой HTML из текста, ссылки — только http(s)/mailto/tel, итог ещё раз проходит санитайзер.
module MarkdownRenderer
  VERSION = 1 # входит в ключ кэша LegalPagesController: увеличить при изменении правил ниже
  TAGS =%w[h2 h3 h4 p ul ol li strong em a blockquote table thead tbody tr th td br hr code del mark].freeze
  ATTRIBUTES = %w[href rel].freeze

  module_function

  def render(text)
    html = engine.render(text.to_s)
    html = html.gsub(/\[\[([^\[\]<>]+)\]\]/) { "<mark>#{Regexp.last_match(1)}</mark>" } # пометки «заполнить» из шаблона
    Rails::HTML5::SafeListSanitizer.new.sanitize(html, tags: TAGS, attributes: ATTRIBUTES).html_safe # rubocop:disable Rails/OutputSafety
  end

  def engine
    @engine ||= Redcarpet::Markdown.new(
      Redcarpet::Render::HTML.new(filter_html: true, no_images: true, no_styles: true, safe_links_only: true,
                                  link_attributes: { rel: "nofollow noopener" }),
      tables: true, autolink: true, strikethrough: true, no_intra_emphasis: true, lax_spacing: true
    )
  end
end
