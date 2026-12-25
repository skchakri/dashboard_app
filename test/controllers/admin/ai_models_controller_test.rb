require "test_helper"

class Admin::AiModelsControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:acme_admin) }

  test "shows the current choice and saves a new one" do
    get admin_ai_models_path
    assert_response :success
    assert_select "input[type=radio][value='opus'][checked]"

    patch admin_ai_models_path, params: { ai_models: { generative_model: "haiku" } }
    assert_redirected_to admin_ai_models_path
    follow_redirect!
    assert_select "input[type=radio][value='haiku'][checked]"
  end

  test "rejects models that aren't offered" do
    [ {}, { ai_models: { generative_model: "made-up" } }, { ai_models: { generative_model: [ "opus" ] } } ].each do |params|
      assert_no_difference("AiModel.count") { patch admin_ai_models_path, params: params }
      assert_redirected_to admin_ai_models_path
      assert flash[:alert].present?
    end
  end

  test "shows whose plan the posts count toward" do
    with_claude { get admin_ai_models_path }

    assert_match "Claude is ready. Posts count toward the usage limits of the Claude Max plan signed in on this computer.", page_text
  end

  test "says what to do when Claude can't write" do
    with_claude(auth_method: "none") { get admin_ai_models_path }
    assert_match "Posts get a standard text right now. #{ClaudeCode::SIGNED_OUT}", page_text

    get admin_ai_models_path
    assert_match "Posts get a standard text right now. #{ClaudeCode::LOCAL_ONLY}", page_text
  end

  test "mentions a model chosen before the switch to Claude" do
    AiModel.create!(company: companies(:acme), generative_model: "gpt-4o")
    get admin_ai_models_path

    assert_match "You chose gpt-4o before, which this app no longer uses.", page_text
    assert_select "input[type=radio][value='opus'][checked]"
  end
end
