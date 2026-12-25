require "test_helper"

class PromotionsControllerTest < ActionDispatch::IntegrationTest
  BRIEF = { social_platform: "twitter", audience_type: "parents", message_tone: "humorous", context_prompt: "gift_idea", custom_message: "Free wrapping" }.freeze

  setup do
    sign_in_as users(:acme_user)
    @product = products(:laptop)
  end

  test "the form starts with sensible choices" do
    get promote_product_path(@product)

    assert_response :success
    assert_select "input[type=radio][checked]", count: 3
    assert_select "input[name=social_platform][value=facebook][checked]"
  end

  test "the form can be reopened with the same brief" do
    get promote_product_path(@product, BRIEF)

    assert_select "input[name=social_platform][value=twitter][checked]"
    assert_select "input[name=audience_type][value=parents][checked]"
    assert_select "input[name=message_tone][value=humorous][checked]"
    assert_select "select[name=context_prompt] option[value=gift_idea][selected]"
    assert_select "textarea[name=custom_message]", /Free wrapping/
  end

  test "shows the post as the plain text that will be published" do
    post promote_product_path(@product), params: BRIEF

    assert_response :success
    assert_select "textarea", 1 do |(textarea)|
      assert_match "Professional Laptop US Edition", textarea.text
      assert_no_match(/<[a-z]/, textarea.text)
    end
    assert_select "[role=tab]", 0
    assert_select "a", text: /Change the brief/ do |(link)|
      assert_includes link["href"], "message_tone=humorous"
    end
  end

  test "suggests the product's own photo before any other image" do
    post promote_product_path(@product), params: BRIEF

    assert_select "[data-image-choice][data-product-photo]", 1
    assert_select "[data-image-choice]:first-child input[checked][value=?]", "https://example.com/laptop.jpg"
    assert_select "[data-post-target=images] [data-image-choice]", 5
  end

  test "can write for all four networks at once" do
    post promote_product_path(@product), params: BRIEF.merge(social_platform: "general")

    assert_select "[role=tab]", 4
    assert_select "[role=tabpanel]", 4
    assert_select "[role=tabpanel][hidden]", 3
  end

  test "failing to generate returns to the form with the brief intact" do
    SocialContentGenerationService.stub(:new, ->(**) { raise "secret detail" }) do
      post promote_product_path(@product), params: BRIEF
    end

    assert_redirected_to promote_product_path(@product, BRIEF)
    follow_redirect!
    assert_match "The post couldn&#39;t be created", response.body
    assert_no_match "secret detail", response.body
  end

  test "rewriting returns plain text and doesn't pay for new images" do
    ImageGenerationService.class_eval { alias_method :original_generate, :generate_images_for_platform }
    ImageGenerationService.define_method(:generate_images_for_platform) { |*| raise "generated images" }

    post regenerate_product_path(@product), params: BRIEF.merge(platform: "twitter"), as: :json

    assert_response :success
    assert response.parsed_body["success"]
    assert_no_match(/<[a-z]/, response.parsed_body["text"])
    assert(response.parsed_body["hashtags"].all? { |hashtag| hashtag.match?(/\A[\p{L}\p{N}_]+\z/) })
  ensure
    ImageGenerationService.class_eval { alias_method :generate_images_for_platform, :original_generate }
  end

  test "returns other images with a readable source" do
    post regenerate_images_product_path(@product), params: { platform: "instagram" }, as: :json

    assert_response :success
    images = response.parsed_body["images"]
    assert_equal 4, images.size
    assert_equal %w[source url variant], images.first.keys.sort
  end

  test "products of other companies can't be promoted" do
    get promote_product_path(products(:tech_router))

    assert_response :not_found
  end
end
