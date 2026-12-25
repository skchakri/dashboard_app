require "test_helper"

class SessionsControllerTest < ActionDispatch::IntegrationTest
  setup { host! "acme.lvh.me" }

  test "names the company on the sign-in page" do
    get login_path

    assert_response :success
    assert_select "h1", "Sign in to ACME Corp"
  end

  test "signs in and out" do
    sign_in_as users(:acme_user)
    get dashboard_path
    assert_response :success

    delete logout_path
    assert_redirected_to login_path
    get dashboard_path
    assert_redirected_to login_path
  end

  test "a wrong password keeps the email and explains what to do" do
    post login_path, params: { email: "user@acme.com", password: "nope" }

    assert_response :unprocessable_entity
    assert_select "[role=alert]", /don't match an account at ACME Corp/
    assert_select "input[type=email][value=?]", "user@acme.com"
  end

  test "an account only works at its own company" do
    post login_path, params: { email: users(:tech_admin).email, password: "password123" }

    assert_response :unprocessable_entity
  end

  test "a missing email is an ordinary failed attempt" do
    post login_path

    assert_response :unprocessable_entity
  end

  test "demo accounts are never shown in production" do
    get login_path
    assert_match "Demo accounts", response.body

    Rails.stub(:env, ActiveSupport::EnvironmentInquirer.new("production")) { get login_path }
    assert_no_match "Demo accounts", response.body
    assert_no_match "password123", response.body
  end

  test "the main domain sends people to the list of companies" do
    [ "localhost:4000", "lvh.me", "dashboard.com" ].each do |host|
      host! host
      get login_path
      assert_redirected_to "http://#{host}/"
      follow_redirect!
      assert_select "a[href=?]", "http://acme.#{host}/login"
    end
  end

  test "companies are found on any domain" do
    %w[acme.localhost acme.lvh.me acme.dashboard.com].each do |host|
      host! host
      get login_path
      assert_select "h1", { text: "Sign in to ACME Corp" }, host
      assert_select "a[href=?]", "http://#{host.delete_prefix("acme.")}/", { text: "Choose another" }, host
    end
  end

  test "an unknown address leads back to the list of companies" do
    host! "nobody.dashboard.com"
    get login_path

    assert_redirected_to "http://dashboard.com/"
  end

  test "looking at the list of companies first doesn't get in the way of signing in" do
    host! "lvh.me"
    with_forgery_protection { get root_path }
    assert response.headers["Set-Cookie"].present?

    sign_in_as users(:acme_user)
    get dashboard_path

    assert_response :success
  end

  test "one company's session doesn't open another" do
    sign_in_as users(:acme_user)
    host! "techsolutions.lvh.me"
    get dashboard_path

    assert_redirected_to login_path
  end

  private

  # Tests run without it. With it, every page sets a session cookie, as it does for real.
  def with_forgery_protection
    ActionController::Base.allow_forgery_protection = true
    yield
  ensure
    ActionController::Base.allow_forgery_protection = false
  end
end
