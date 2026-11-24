# Ручной порядок записей (преподаватели, предметы, отзывы, вопросы).
module Positioned
  extend ActiveSupport::Concern

  included do
    scope :ordered, -> { order(:position, :id) }
    before_create :assign_next_position, if: -> { position.to_i.zero? }
  end

  class_methods do
    # Принимает id в нужном порядке. Неизвестные id игнорируются.
    def reorder!(ids)
      ids = Array(ids).map(&:to_i).uniq
      known = where(id: ids).pluck(:id).to_set
      transaction do
        ids.select { known.include?(it) }.each_with_index do |id, index|
          where(id: id).update_all(position: index + 1, updated_at: Time.current)
        end
      end
    end
  end

  private
    def assign_next_position
      self.position = (self.class.maximum(:position) || 0) + 1
    end
end
