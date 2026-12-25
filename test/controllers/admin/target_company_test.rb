require "test_helper"

# Admins of the "default" company manage every other company
class Admin::TargetCompanyTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:head_office_admin) }

  test "every section asks for a company first" do
    [ admin_products_path, admin_users_path, admin_cost_reports_path, admin_ai_models_path, upload_admin_products_path ].each do |path|
      get path
      assert_response :success, path
      assert_select "h1", "Choose a company"
      assert_select "a[href=?]", "#{path}?company_id=#{companies(:acme).id}"
    end
  end

  test "the choice travels with the links and forms" do
    get admin_products_path(company_id: companies(:tech).id)

    assert_select "tbody tr", 1
    assert_select "a[href=?]", admin_product_path(products(:tech_router), company_id: companies(:tech).id)
    assert_select "nav a[href=?]", admin_users_path(company_id: companies(:tech).id)
    assert_select "select[name=company_id] option[selected]", "Tech Solutions"
  end

  test "changes stay in the chosen company" do
    patch admin_ai_models_path(company_id: companies(:tech).id), params: { ai_models: { generative_model: "sonnet" } }

    assert_redirected_to admin_ai_models_path(company_id: companies(:tech).id)
    assert_equal "sonnet", AiModel.find_by!(company: companies(:tech)).generative_model
  end

  test "other admins can't switch company" do
    delete logout_path
    sign_in_as users(:acme_admin)
    get admin_users_path(company_id: companies(:tech).id)

    assert_no_match users(:tech_admin).email, response.body
  end
end
