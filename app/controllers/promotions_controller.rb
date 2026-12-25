class PromotionsController < ApplicationController
  layout "dashboard"

  AUDIENCES = [
    { id: "millennials", name: "Millennials (25-40)", description: "Tech-savvy, value-conscious, environmentally aware" },
    { id: "gen_z", name: "Gen Z (18-25)", description: "Digital natives, socially conscious, authentic" },
    { id: "gen_x", name: "Gen X (40-55)", description: "Practical, brand loyal, family-focused" },
    { id: "baby_boomers", name: "Baby Boomers (55+)", description: "Traditional, quality-focused, brand trusting" },
    { id: "professionals", name: "Young Professionals", description: "Career-focused, time-conscious, efficiency-minded" },
    { id: "parents", name: "Parents", description: "Safety-conscious, value-seeking, family-oriented" },
    { id: "students", name: "Students", description: "Budget-conscious, trend-aware, social" }
  ].freeze

  TONES = [
    { id: "friendly", name: "Friendly & Warm", description: "Approachable, welcoming, like talking to a friend" },
    { id: "professional", name: "Professional", description: "Business-like, credible, authoritative" },
    { id: "exciting", name: "Exciting & Energetic", description: "Dynamic, enthusiastic, motivating" },
    { id: "luxurious", name: "Luxurious & Premium", description: "Sophisticated, exclusive, high-end" },
    { id: "casual", name: "Casual & Conversational", description: "Relaxed, natural, everyday language" },
    { id: "inspiring", name: "Inspiring & Motivational", description: "Uplifting, encouraging, aspirational" },
    { id: "humorous", name: "Humorous & Playful", description: "Fun, witty, entertaining" }
  ].freeze

  CONTEXTS = [
    { id: "seasonal_sale", name: "Seasonal Sale", prompt: "This product is part of our seasonal sale with limited-time pricing. Emphasize urgency and value." },
    { id: "new_arrival", name: "New Product Launch", prompt: "This is a brand new product we just launched. Focus on innovation and being first to market." },
    { id: "customer_favorite", name: "Customer Favorite", prompt: "This product is highly rated by customers. Include social proof and testimonials." },
    { id: "eco_friendly", name: "Eco-Friendly Focus", prompt: "Highlight the sustainable and environmentally friendly aspects of this product." },
    { id: "back_in_stock", name: "Back in Stock", prompt: "This popular product is back in stock after being sold out. Create excitement about availability." },
    { id: "bundle_offer", name: "Bundle Deal", prompt: "This product is available as part of a special bundle deal. Focus on value and savings." },
    { id: "gift_idea", name: "Perfect Gift", prompt: "Position this product as an ideal gift for someone special. Emphasize thoughtfulness." },
    { id: "professional_use", name: "Professional Quality", prompt: "Emphasize the professional-grade quality and reliability for business use." },
    { id: "lifestyle_upgrade", name: "Lifestyle Upgrade", prompt: "Show how this product can improve and elevate the customers daily life." }
  ].freeze

  # Image sizes per platform, used when only the images are regenerated
  IMAGE_CONFIGS = {
    "facebook" => { platform: "facebook", image_size: "1200x630", image_ratio: "1.91:1" },
    "instagram" => { platform: "instagram", image_size: "1080x1080", image_ratio: "1:1" },
    "twitter" => { platform: "twitter", image_size: "1200x675", image_ratio: "1.78:1" },
    "linkedin" => { platform: "linkedin", image_size: "1200x627", image_ratio: "1.91:1" }
  }.freeze

  DEFAULTS = { audience_type: "millennials", message_tone: "friendly", social_platform: "facebook" }.freeze

  before_action :set_product
  before_action :set_user_market

  def show
    @settings = DEFAULTS.merge(settings)
  end

  def create
    @settings = settings
    @posts = generate_posts(settings[:social_platform] || "general")
    render :result
  rescue StandardError => e
    Rails.logger.error "Failed to generate content: #{e.message}"
    redirect_to promote_product_path(@product, settings), alert: "The post couldn't be created. Try again in a moment.", status: :see_other
  end

  def regenerate
    post = generate_posts(params[:platform] || "general", images: false).find { |content| content[:platform] == params[:platform] }
    return render json: { success: false, error: "There is no post for that network." }, status: :unprocessable_entity unless post

    render json: {
      success: true,
      text: helpers.plain_post_text(post[:content]),
      title: helpers.plain_post_text(post[:title]),
      hashtags: helpers.post_hashtags(post)
    }
  rescue StandardError => e
    Rails.logger.error "Failed to regenerate content: #{e.message}"
    render json: { success: false, error: "The new text couldn't be written. Try again in a moment." }, status: :internal_server_error
  end

  def regenerate_images
    images = ImageGenerationService.new(
      product: @product,
      market: @user_market,
      audience_type: params[:audience_type].presence || DEFAULTS[:audience_type],
      message_tone: params[:message_tone].presence || DEFAULTS[:message_tone],
      user: current_user
    ).generate_images_for_platform(IMAGE_CONFIGS.fetch(params[:platform], IMAGE_CONFIGS["instagram"]))

    render json: {
      success: true,
      images: images.map { |image| image.slice(:url, :variant).merge(source: helpers.image_source_label(image)) }
    }
  rescue StandardError => e
    Rails.logger.error "Failed to regenerate images: #{e.message}"
    render json: { success: false, error: "New images couldn't be created. Try again in a moment." }, status: :internal_server_error
  end

  private

  def set_product
    @product = current_company.products.find(params[:id])
  end

  def set_user_market
    @user_market = current_user.market || current_company.markets.active.first
  end

  # What the form was filled in with, so results can link back to it unchanged
  def settings
    params.permit(:audience_type, :message_tone, :social_platform, :context_prompt, :custom_message).to_h.symbolize_keys.compact_blank
  end

  def generate_posts(platform, images: true)
    SocialContentGenerationService.new(
      product: @product,
      market: @user_market,
      audience_type: settings[:audience_type],
      message_tone: settings[:message_tone],
      custom_message: build_custom_message,
      social_platform: platform,
      user: current_user
    ).generate_content(images: images)
  end

  # The chosen context's instructions, followed by whatever the user added
  def build_custom_message
    context = CONTEXTS.find { |option| option[:id] == settings[:context_prompt] }
    added = settings[:custom_message]
    return added unless context

    added ? "#{context[:prompt]} Additional context: #{added}" : context[:prompt]
  end
end
