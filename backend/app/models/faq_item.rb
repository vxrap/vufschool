class FaqItem < ApplicationRecord
  include Positioned

  normalizes :question, with: ->(v) { v.squish }
  normalizes :answer, with: ->(v) { v.strip }

  validates :question, presence: true, length: { maximum: 200 }
  validates :answer, presence: true, length: { maximum: 2000 }

  validates :published, inclusion: { in: [ true, false ] }

  scope :published, -> { where(published: true) }
end
