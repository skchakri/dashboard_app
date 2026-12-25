ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"
require "minitest/mock"

# Tests must never reach a paid API, even on a machine that has a real key configured.
module NoLlmClient
  private

  def initialize_llm_client = nil
end
ContentGenerationService.prepend(NoLlmClient)
ImageGenerationService.prepend(NoLlmClient)

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all
  end
end

class ActionDispatch::IntegrationTest
  def sign_in_as(user, password: "password123")
    host! "#{user.company.subdomain}.lvh.me"
    post login_path, params: { email: user.email, password: password }
    assert_redirected_to dashboard_path
  end

  # Text of the page without markup or repeated whitespace
  def page_text
    css_select("main").text.squish
  end
end
