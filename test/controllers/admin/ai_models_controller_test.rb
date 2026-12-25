require "test_helper"

class Admin::AiModelsControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:acme_admin) }

  test "shows the current choice and saves a new one" do
    get admin_ai_models_path
    assert_response :success
    assert_select "input[type=radio][value='gpt-4o-mini'][checked]"

    patch admin_ai_models_path, params: { ai_models: { generative_model: "gpt-4o" } }
    assert_redirected_to admin_ai_models_path
    follow_redirect!
    assert_select "input[type=radio][value='gpt-4o'][checked]"
  end

  test "rejects models that aren't offered" do
    [ {}, { ai_models: { generative_model: "made-up" } }, { ai_models: { generative_model: "gpt-4o", image_model: "dall-e-3" } } ].each do |params|
      assert_no_difference("AiModel.count") { patch admin_ai_models_path, params: params }
      assert_redirected_to admin_ai_models_path
      assert flash[:alert].present?
    end
  end

  test "says so when the saved model no longer exists" do
    AiModel.create!(company: companies(:acme), generative_model: "gpt-4-turbo", image_model: "dall-e-3")
    get admin_ai_models_path

    assert_match "The model you chose before, gpt-4-turbo, no longer exists. GPT-4o Mini writes the posts", page_text
    assert_select "input[type=radio][value='gpt-4o-mini'][checked]"
  end

  test "image models can be chosen as soon as the app has one" do
    get admin_ai_models_path
    assert_match "AI images aren't available", page_text

    stub_const(AiModel, :IMAGE_MODELS, [ { id: "painter-1", name: "Painter", description: "Paints" } ]) do
      patch admin_ai_models_path, params: { ai_models: { generative_model: "gpt-4o", image_model: "painter-1" } }
      get admin_ai_models_path
      assert_select "input[type=radio][value='painter-1'][checked]"
      assert_select "input[type=radio][value='disabled']"
      assert_no_match "AI images aren't available", page_text
    end
  end
end
