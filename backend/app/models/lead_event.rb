# Лента заявки: создание, смена статуса, преподаватель, пробное, правки, заметки.
class LeadEvent < ApplicationRecord
  KINDS = %w[created status teacher trial edit note].freeze

  belongs_to :lead
  belongs_to :user, optional: true

  validates :kind, inclusion: { in: KINDS }
  validates :body, presence: true, length: { maximum: 2000 }, if: -> { kind == "note" }
end
