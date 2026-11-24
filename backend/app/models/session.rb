class Session < ApplicationRecord
  IDLE_TIMEOUT = 14.days
  ABSOLUTE_TIMEOUT = 30.days
  TOUCH_EVERY = 1.hour

  belongs_to :user

  # Сессия умирает после 14 дней без активности и не позже 30 дней после входа.
  scope :expired, -> { where(updated_at: ...IDLE_TIMEOUT.ago).or(where(created_at: ...ABSOLUTE_TIMEOUT.ago)) }

  def expired?
    updated_at < IDLE_TIMEOUT.ago || created_at < ABSOLUTE_TIMEOUT.ago
  end

  def touch_if_stale
    touch if updated_at < TOUCH_EVERY.ago
  end
end
