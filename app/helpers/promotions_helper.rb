module PromotionsHelper
  PLATFORMS = {
    "facebook" => { name: "Facebook", url: "https://www.facebook.com/" },
    "instagram" => { name: "Instagram", url: "https://www.instagram.com/" },
    "twitter" => { name: "X (Twitter)", url: "https://x.com/compose/post" },
    "linkedin" => { name: "LinkedIn", url: "https://www.linkedin.com/feed/" }
  }.freeze

  # Emoji are post content here, not icons.
  POST_EMOJI = {
    "😊" => "Smile", "😍" => "Heart eyes", "🚀" => "Rocket", "✨" => "Sparkles", "🔥" => "Fire",
    "🎉" => "Party", "💡" => "Light bulb", "👍" => "Thumbs up", "❤️" => "Heart", "👉" => "Pointing right"
  }.freeze

  IMAGE_SOURCES = {
    "product_photo" => "Product photo",
    "ai_generated" => "AI image",
    "stock_photo" => "Stock photo",
    "generic_photo" => "Stock photo",
    "generated_placeholder" => "Sample photo",
    "text_placeholder" => "Name card"
  }.freeze

  def platform_name(platform)
    PLATFORMS.dig(platform.to_s, :name) || "General"
  end

  def image_source_label(image)
    IMAGE_SOURCES.fetch(image[:type], "Photo")
  end

  # The product's own photos. They come first because they show what is being sold.
  def product_photos(product)
    product.product_images.first(4).filter_map.with_index(1) do |image, number|
      url = product_image_src(image)
      { url: url, variant: "product-#{number}", type: "product_photo" } if url
    end
  end

  # Networks end a hashtag at the first space or hyphen, so "united states" has to be joined up.
  def post_hashtags(post)
    Array(post[:hashtags]).map { |hashtag| hashtag.to_s.gsub(/[^\p{L}\p{N}_]/, "") }.reject(&:blank?).uniq
  end

  # The writer returns HTML, but social networks only take plain text. Showing plain text
  # means the editor, the character count and the clipboard all match what gets posted.
  def plain_post_text(html)
    text = html.to_s.gsub(%r{<br\s*/?>|</(p|div|li|h[1-6])>}i, "\n")
    CGI.unescapeHTML(strip_tags(text)).gsub(/\n{3,}/, "\n\n").strip
  end
end
