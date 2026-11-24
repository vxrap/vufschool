# Юридические страницы. Текст — Markdown, рендерится без HTML (см. MarkdownRenderer).
class Page < ApplicationRecord
  SLUGS = { "privacy" => "Политика конфиденциальности", "offer" => "Договор-оферта" }.freeze

  normalizes :title, with: ->(v) { v.squish }

  validates :slug, inclusion: { in: SLUGS.keys }, uniqueness: true
  validates :title, presence: true, length: { maximum: 120 }
  validates :body, length: { maximum: 100_000 }

  def self.for(slug)
    find_by(slug: slug) || new(slug: slug, title: SLUGS.fetch(slug), body: "")
  end

  # Шаблон из сидов содержит пометки [[…]] — пока они есть, документ считается незаполненным.
  def filled?
    body.strip.length > 200 && !body.include?("[[")
  end
end
