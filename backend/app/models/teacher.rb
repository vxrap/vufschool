class Teacher < ApplicationRecord
  include Positioned
  include ListAttributes

  PHOTO_TYPES = %w[image/jpeg image/png image/webp].freeze
  PHOTO_MAX_SIZE = 10.megabytes

  has_one_attached :photo do |attachable|
    attachable.variant :card, resize_to_fill: [ 800, 600, { crop: :attention } ], format: :webp,
                              saver: { quality: 82, strip: true }, preprocessed: true
    attachable.variant :thumb, resize_to_fill: [ 96, 96, { crop: :attention } ], format: :webp,
                               saver: { quality: 80, strip: true }, preprocessed: true
  end

  has_many :teacher_subjects, dependent: :delete_all
  has_many :subjects, through: :teacher_subjects
  has_many :leads, dependent: :nullify

  string_list :highlights
  object_list :details, keys: %w[title text]
  normalizes :name, :short_name, :initials, :details_label, with: ->(v) { v.squish }

  before_validation :fill_derived_names

  validates :name, presence: true, length: { maximum: 80 }
  validates :short_name, length: { maximum: 40 }
  validates :initials, length: { maximum: 3 }
  validates :details_label, length: { maximum: 60 }
  validates :highlights, string_list: { max_items: 5, max_length: 220 }
  validates :details, object_list: { max_items: 10, lengths: { "title" => 80, "text" => 2000 }, required: %w[text] }

  validates :published, inclusion: { in: [ true, false ] }

  scope :published, -> { where(published: true) }

  def photo?
    photo.attached?
  end

  private
    # «Артём Филимонов» → инициалы «АФ», короткое имя «Артём Ф.»
    def fill_derived_names
      parts = name.to_s.split
      self.initials = parts.first(2).map { it[0] }.join.upcase if initials.blank? && parts.any?
      self.short_name = [ parts[0], parts[1] && "#{parts[1][0]}." ].compact.join(" ") if short_name.blank? && parts.any?
    end
end
