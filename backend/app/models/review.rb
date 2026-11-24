class Review < ApplicationRecord
  include Positioned

  normalizes :author_name, :author_caption, with: ->(v) { v.squish }
  normalizes :body, with: ->(v) { v.strip }

  validates :author_name, presence: true, length: { maximum: 60 }
  validates :author_caption, length: { maximum: 80 }
  validates :body, presence: true, length: { maximum: 600 }
  validates :rating, inclusion: { in: 1..5 }

  validates :published, :example, inclusion: { in: [ true, false ] }

  scope :published, -> { where(published: true) }
end
