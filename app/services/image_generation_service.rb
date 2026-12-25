# Stock photos to go with a post. The product's own photos are offered first, on the page itself.
class ImageGenerationService
  def initialize(product:)
    @product = product
  end

  def generate_images_for_platform(platform_config)
    (1..4).map { |variant_number| stock_image(platform_config, variant_number) }
  end

  private

  def stock_image(platform_config, variant_number)
    width, height = platform_config[:image_size].split("x").map(&:to_i)

    image_sources = [
      # Lorem Picsum - the seed keeps the preview, the download and the chosen image identical
      {
        url: "https://picsum.photos/seed/#{SecureRandom.hex(4)}/#{width}/#{height}",
        type: "generated_placeholder"
      },
      # Business-focused stock image from Unsplash
      {
        url: "https://images.unsplash.com/photo-1556740758-90de374c12ad?w=#{width}&h=#{height}&fit=crop&crop=center",
        type: "stock_photo"
      },
      # Professional placeholder with good colors
      {
        url: "https://via.placeholder.com/#{width}x#{height}/2563eb/ffffff?text=#{ERB::Util.url_encode(@product.base_name.truncate(24, separator: " ", omission: ""))}",
        type: "text_placeholder"
      },
      # Technology-focused image from Unsplash
      {
        url: "https://images.unsplash.com/photo-1498050108023-c5249f4df085?w=#{width}&h=#{height}&fit=crop&crop=center",
        type: "generic_photo"
      }
    ]

    # Cycle through different sources for variety
    source = image_sources[(variant_number - 1) % image_sources.length]

    {
      id: "#{platform_config[:platform]}_fallback_#{variant_number}",
      url: source[:url],
      platform: platform_config[:platform],
      size: platform_config[:image_size],
      ratio: platform_config[:image_ratio],
      variant: variant_number,
      type: source[:type]
    }
  end
end
