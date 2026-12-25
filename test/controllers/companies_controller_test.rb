require "test_helper"

class CompaniesControllerTest < ActionDispatch::IntegrationTest
  test "links every company to its own address on the current domain and port" do
    host! "example.com:4000"
    get companies_path

    assert_response :success
    assert_select "a[href=?]", "http://acme.example.com:4000/login", text: /ACME Corp/
    assert_select "html", count: 1
  end
end
