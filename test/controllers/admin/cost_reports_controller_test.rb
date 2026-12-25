require "test_helper"
require "csv"

class Admin::CostReportsControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:acme_admin) }

  test "every figure covers the chosen period and only this company" do
    get admin_cost_reports_path
    assert_response :success
    assert_select "dd", "1"
    assert_select "dd", "1.5K"
    assert_select "tbody td[data-label=Requests]", text: "1", count: 2
    assert_select "tbody td[data-label=Tokens]", text: "1,500", count: 2

    get admin_cost_reports_path(date_range: "90_days")
    assert_select "dd", "1 for text, 1 for images"
    assert_select "tbody td[data-label=Requests]", text: "2", count: 1
  end

  test "charts every day, including days without usage" do
    { "7_days" => 7, "30_days" => 30, "90_days" => 90 }.each do |range, days|
      get admin_cost_reports_path(date_range: range)
      assert_select "[data-bar-chart-target=column]", { count: days }, range
    end
  end

  test "handles every period and unknown ones" do
    %w[current_month last_month nonsense].each do |range|
      get admin_cost_reports_path(date_range: range)
      assert_response :success, range
    end
  end

  test "shows a person's requests with AI output as text, not markup" do
    get admin_cost_reports_user_path(users(:acme_user))

    assert_response :success
    assert_select "main script", 0
    assert_match "&lt;script&gt;", response.body
  end

  test "doesn't show people from other companies" do
    get admin_cost_reports_user_path(users(:tech_admin))

    assert_redirected_to admin_cost_reports_path
  end

  test "exports the period as CSV" do
    get admin_cost_reports_export_path(format: :csv, date_range: "30_days")

    assert_response :success
    assert_equal "text/csv", response.media_type
    assert_equal 2, CSV.parse(response.body).size
  end
end
