require "test_helper"

class ImageGenerationServiceTest < ActiveSupport::TestCase
  test "never asks for an AI image while there is no working image model" do
    AiModel.create!(company: companies(:acme), generative_model: "gpt-4o", image_model: "dall-e-3")
    service = ImageGenerationService.new(product: products(:laptop), market: nil, audience_type: "parents", message_tone: "friendly")
    service.instance_variable_set(:@llm_client, true)

    images = RubyLLM::Image.stub(:paint, ->(*, **) { flunk "asked for an AI image" }) do
      service.generate_images_for_platform({ platform: "facebook", image_size: "1200x630" })
    end

    assert_equal 4, images.size
    assert_includes images.pluck(:url).join(" "), "text=Professional%20Laptop"
  end
end
