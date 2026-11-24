ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"
require_relative "test_helpers/session_test_helper"

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    setup { Rails.cache.clear }
  end
end

module ApiTestHelpers
  def json
    JSON.parse(response.body)
  end

  def lead_payload(overrides = {})
    {
      lead: { grade: 8, subject: "phys", goal: "oge", lesson_format: "group", name: "Мария", phone: "+7 (999) 111-22-33",
              contact_method: "messenger", consent: true }.merge(overrides),
      form_token: FormToken.generate(now: 10.seconds.ago),
      website: ""
    }
  end

  # Включает CSRF-проверку (в тестовой среде она по умолчанию выключена).
  def with_forgery_protection
    previous = ActionController::Base.allow_forgery_protection
    ActionController::Base.allow_forgery_protection = true
    yield
  ensure
    ActionController::Base.allow_forgery_protection = previous
  end
end

ActiveSupport.on_load(:action_dispatch_integration_test) do
  include ApiTestHelpers
end
