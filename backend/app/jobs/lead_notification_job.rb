class LeadNotificationJob < ApplicationJob
  queue_as :default
  discard_on ActiveJob::DeserializationError # заявку успели удалить

  def perform(lead)
    LeadNotifier.new(lead).deliver
  end
end
