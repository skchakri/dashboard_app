require "test_helper"

class DashboardControllerTest < ActionDispatch::IntegrationTest
  test "shows the products sold in the user's market with their local name and offer" do
    sign_in_as users(:acme_user)
    get dashboard_path

    assert_response :success
    assert_select "h2", "Professional Laptop US Edition"
    assert_select ".ticket-offer", /\$999\.00/
    assert_select "s", "$1,250.00"
    assert_no_match "Copper Kettle", response.body
    assert_no_match "Office Router", response.body
  end

  test "opening the dashboard never generates content" do
    sign_in_as users(:acme_user)

    ContentGenerationService.stub(:new, ->(*) { flunk "the dashboard generated content" }) do
      assert_no_enqueued_jobs { get dashboard_path }
    end
    assert_response :success
  end

  test "filters by text, category and offer" do
    sign_in_as users(:acme_user)

    { q: "us edition", category: categories(:electronics).id, offer: "1" }.each do |filter, value|
      get dashboard_path(filter => value)
      assert_select "h2", { text: "Professional Laptop US Edition" }, "#{filter} should find the laptop"
    end

    get dashboard_path(q: "toaster")
    assert_select "h2", "No products match"
  end

  test "explains an empty market" do
    users(:acme_user).update!(market: markets(:uk))
    sign_in_as users(:acme_user)
    get dashboard_path

    assert_select "h2", "Nothing is on sale in United Kingdom yet"
  end

  test "the admin overview only counts the admin's own company" do
    sign_in_as users(:acme_admin)
    get dashboard_path
    assert_redirected_to admin_dashboard_path
    follow_redirect!

    assert_response :success
    assert_match "2 Active products of 3 in the catalog", page_text.gsub(/Active products 2/, "2 Active products")
    assert_select "dl div", /AI request\s+1\s+Last 30 days/
    assert_select "li", /Text for Facebook/
    assert_select "li", { text: /Text for LinkedIn/, count: 0 }
    assert_match "1 product with 10 or fewer in stock", page_text
    assert_match "1 product without an image", page_text
    assert_match "1 product not available in any market", page_text
  end

  test "the overview is for admins" do
    sign_in_as users(:acme_user)
    get admin_dashboard_path

    assert_redirected_to dashboard_path
  end
end
