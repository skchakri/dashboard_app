require "test_helper"

class ImageGenerationServiceTest < ActiveSupport::TestCase
  test "offers four different pictures in the size the network wants" do
    images = ImageGenerationService.new(product: products(:laptop)).generate_images_for_platform({ platform: "facebook", image_size: "1200x630" })

    assert_equal 4, images.pluck(:url).uniq.size
    assert(images.all? { |image| image[:url].match?(/1200.*630/) })
    assert_includes images.pluck(:url).join(" "), "text=Professional%20Laptop"
  end
end
