# Ежедневная уборка: файлы, которые ни к чему не прикреплены (например, остались после замены фото),
# и сессии админки, которые уже не могут быть возобновлены.
class HousekeepingJob < ApplicationJob
  queue_as :default

  def perform
    ActiveStorage::Blob.unattached.where(created_at: ..1.day.ago).find_each(&:purge_later)
    Session.expired.in_batches.delete_all
  end
end
