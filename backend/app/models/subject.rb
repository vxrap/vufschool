class Subject < ApplicationRecord
  include Positioned
  include ListAttributes

  has_many :teacher_subjects, dependent: :delete_all
  has_many :teachers, through: :teacher_subjects
  has_many :leads, dependent: :nullify

  string_list :topics
  normalizes :key, with: ->(k) { k.strip.downcase }
  normalizes :name, :tab_label, :accusative, :school_note, with: ->(v) { v.squish }

  validates :key, presence: true, uniqueness: true, length: { maximum: 30 },
                  format: { with: /\A[a-z][a-z0-9_-]*\z/ }
  validates :name, presence: true, length: { maximum: 60 }
  validates :tab_label, :accusative, length: { maximum: 60 }
  validates :school_note, length: { maximum: 120 }
  validates :topics, string_list: { max_items: 12, max_length: 80 }

  validates :published, inclusion: { in: [ true, false ] }

  scope :published, -> { where(published: true) }

  def tab_label_or_name
    tab_label.presence || name
  end

  def accusative_or_name
    accusative.presence || name.downcase
  end

  def published_teachers
    teachers.select(&:published?).sort_by { [ it.position, it.id ] }
  end
end
