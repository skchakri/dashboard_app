require "test_helper"

class Admin::UsersControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:acme_admin) }

  test "lists only people in the admin's company" do
    get admin_users_path

    assert_response :success
    assert_select "tbody tr", 2
    assert_no_match users(:tech_admin).email, response.body
  end

  test "adds a person to the admin's company" do
    assert_difference -> { companies(:acme).users.count }, 1 do
      post admin_users_path, params: { user: { email: "new@acme.com", role: "user", password: "secret1", password_confirmation: "secret1" } }
    end
    assert_redirected_to admin_users_path
  end

  test "reopens the form with the problem next to the field" do
    post admin_users_path, params: { user: { email: "new@acme.com", role: "user", password: "abc", password_confirmation: "abc" } }

    assert_response :unprocessable_entity
    assert_select "details[open] #user_password_error", /too short/
    assert_select "input[type=email][value='new@acme.com']"
  end

  test "deletes a person who has no usage history" do
    person = companies(:acme).users.create!(email: "gone@acme.com", password: "secret1")

    assert_difference("User.count", -1) { delete admin_user_path(person) }
  end

  test "keeps people whose usage is in the cost reports" do
    assert_no_difference("User.count") { delete admin_user_path(users(:acme_user)) }
    assert_match "cost reports", flash[:alert]
  end

  test "can't delete yourself or anyone in another company" do
    assert_no_difference "User.count" do
      delete admin_user_path(users(:acme_admin))
      assert_match "your own account", flash[:alert]

      delete admin_user_path(users(:tech_admin))
      assert_response :not_found
    end
  end
end
