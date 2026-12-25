require "test_helper"

Capybara.enable_aria_label = true # find icon buttons by the name screen readers announce

# Chrome reports an element of a page that was just replaced as an unknown error, and Capybara 3.40
# (the latest) doesn't look again after that one.
Capybara::Selenium::Driver.prepend(Module.new do
  def invalid_element_errors = super | [ Selenium::WebDriver::Error::UnknownError ]
end)

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [ 1280, 900 ] do |options|
    # Company addresses work offline, and nothing is fetched from other sites
    options.add_argument("--host-resolver-rules=MAP *.lvh.me 127.0.0.1, MAP * ~NOTFOUND, EXCLUDE 127.0.0.1")
  end

  # Every test gets its own browser. Capybara 3.40 (the latest) clears a reused one with a command
  # that Chrome now rejects: "* is not a valid URL". This has to be a method, because Rails runs
  # `teardown do` blocks after Capybara has cleared the browser.
  def teardown
    page.driver.quit
    Capybara.app_host = nil
  end

  def sign_in_as(user, password: "password123")
    Capybara.app_host = "http://#{user.company.subdomain}.lvh.me"
    visit login_path
    fill_in "Email", with: user.email
    fill_in "Password", with: password
    click_on "Sign in"
    assert_no_current_path login_path
  end
end
