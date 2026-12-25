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

  test "shows the post exactly as Claude wrote it" do
    text = "We <3 this laptop & so will you: 5 < 6\n\n#Laptop"

    with_claude(answer: { twitter: claude_post(text, headline: "Work & play") }) do |claude|
      post promote_product_path(@product), params: BRIEF
      assert_includes claude.prompt, "Free wrapping"
    end

    assert_response :success
    assert_select "textarea", 1 do |(textarea)|
      assert_equal text, textarea.text.delete_prefix("\n")
    end
    assert_select "[data-post-target=title]", "Work & play"
    assert_match "Written for Parents in a humorous and playful tone.", page_text
    assert_no_match "standard text", page_text
    assert_select "[role=tab]", 0
    assert_select "a", text: /Change the brief/ do |(link)|
      assert_includes link["href"], "message_tone=humorous"
    end
  end

  test "says why a post has a standard text" do
    with_claude(output: claude_error("You've hit your session limit · resets 3:45pm")) do
      post promote_product_path(@product), params: BRIEF
    end

    assert_match "Claude couldn't write this post, so it has a standard text. Claude Code reported: You've hit your session limit · resets 3:45pm", page_text
    assert_select "textarea", /Professional Laptop US Edition/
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

  test "rewriting returns a new text with hashtags that work" do
    with_claude(answer: { twitter: claude_post("Another take", headline: "New", hashtags: [ "#work-life", "Laptop" ]) }) do
      post regenerate_product_path(@product), params: BRIEF.merge(platform: "twitter"), as: :json
    end

    assert_response :success
    assert_equal({ "success" => true, "text" => "Another take", "title" => "New", "hashtags" => %w[worklife Laptop] }, response.parsed_body)
  end

  test "rewriting for an unknown network doesn't bother Claude" do
    with_claude(answer: {}) do |claude|
      [ "myspace", nil ].each { |platform| post regenerate_product_path(@product), params: BRIEF.merge(platform: platform), as: :json }
      assert_not claude.asked?
    end

    assert_response :unprocessable_entity
    assert_equal "There is no post for that network.", response.parsed_body["error"]
  end

  test "rewriting never replaces a text with a standard one" do
    with_claude(auth_method: "none") do
      post regenerate_product_path(@product), params: BRIEF.merge(platform: "twitter"), as: :json
    end

    assert_response :service_unavailable
    assert_equal({ "success" => false, "error" => ClaudeCode::SIGNED_OUT }, response.parsed_body)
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
