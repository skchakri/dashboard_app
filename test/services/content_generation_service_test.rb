require "test_helper"

class ContentGenerationServiceTest < ActiveSupport::TestCase
  NETWORKS = %w[facebook instagram twitter linkedin].freeze

  test "writes for all networks in one request" do
    answer = NETWORKS.index_with { |network| claude_post("Hello #{network}", headline: "For #{network}", hashtags: [ network ]) }

    with_claude(answer: answer) do |claude|
      posts = write(*NETWORKS)

      assert_equal NETWORKS, posts.pluck(:platform)
      assert_equal({ platform: "twitter", title: "For twitter", content: "Hello twitter", hashtags: [ "twitter" ], max_chars: 280 }, posts[2])
      NETWORKS.each { |network| assert_match(/^#{network}: .+ At most [\d]+ characters\.$/, claude.prompt) }
    end
  end

  test "tells Claude what this market calls the product and what it costs there" do
    with_claude(answer: { twitter: claude_post("Hello") }) do |claude|
      service(custom_message: "Free wrapping").generate_posts([ config("twitter") ])

      assert_includes claude.prompt, "Name: Professional Laptop US Edition"
      assert_includes claude.prompt, "Price: $999.00, on offer until #{product_markets(:laptop_us).special_price_end.strftime("%B %-d, %Y")}. The regular price is $1,250.00."
      assert_includes claude.prompt, "<notes>Free wrapping</notes>"

      service(market: markets(:uk)).generate_posts([ config("twitter") ])
      assert_includes claude.prompt, "Price: £1,100.00\n"
    end
  end

  test "writes with the model chosen on the AI models page, or the default when that one is gone" do
    assert_equal "opus", model_for(products(:laptop))

    choice = AiModel.create!(company: companies(:acme), generative_model: "haiku")
    assert_equal "haiku", model_for(products(:laptop))
    assert_equal "opus", model_for(products(:tech_router))

    choice.update!(generative_model: "gpt-4o")
    assert_equal "opus", model_for(products(:laptop))
  end

  test "logs what each request really took" do
    with_claude(answer: { twitter: claude_post("Hello X"), facebook: claude_post("Hello Facebook") }) do
      assert_difference("AiUsageLog.count", 1) { service(user: users(:acme_user)).generate_posts([ config("twitter"), config("facebook") ]) }
    end

    log = AiUsageLog.order(:id).last
    assert_equal [ "claude-opus-5-6", 1202, 300, 0, "general" ], [ log.ai_model, log.input_tokens, log.output_tokens, log.cost_cents, log.platform ]
    assert_equal "twitter: Hello X\n\nfacebook: Hello Facebook", log.response_text
  end

  test "uses standard texts and says why when Claude can't write" do
    with_claude(auth_method: "none") do
      assert_no_difference("AiUsageLog.count") do
        posts = service(user: users(:acme_user)).generate_posts([ config("twitter"), config("facebook") ])

        assert_equal [ ClaudeCode::SIGNED_OUT ], posts.pluck(:problem).uniq
        assert(posts.all? { |post| post[:content].include?("Professional Laptop US Edition") })
      end
    end
  end

  test "standard texts show the price the way people write it" do
    NETWORKS.each { |network| assert_includes standard_text(network)[:content], "$999.00", network }
    assert_includes standard_text("facebook", market: markets(:uk))[:content], "£1,100.00"
  end

  test "standard texts only promise an offer while one runs" do
    with_offer = standard_text("facebook")
    assert_match "Special price", with_offer[:content]
    assert_match "Special Offer", with_offer[:title]

    without_offer = standard_text("facebook", market: markets(:uk))
    assert_no_match(/special/i, without_offer[:content])
    assert_no_match(/special/i, without_offer[:title])
  end

  test "standard texts are plain text with hashtags that survive on every network" do
    NETWORKS.each do |network|
      post = standard_text(network)
      assert_no_match(/<[a-z]/, post[:content], network)
      assert_includes post[:content], "#laptop001 ", network
      assert_equal "laptop001", post[:hashtags].first
      assert(post[:hashtags].all? { |hashtag| hashtag.match?(/\A[\p{L}\p{N}_]+\z/) }, post[:hashtags].inspect)
    end
  end

  private

  def service(product: products(:laptop), market: markets(:us), **options)
    ContentGenerationService.new(product: product, market: market, audience_type: "professionals", message_tone: "friendly", **options)
  end

  def config(network)
    { platform: network, max_chars: network == "twitter" ? 280 : 2200 }
  end

  def write(*networks)
    service.generate_posts(networks.map { |network| config(network) })
  end

  def model_for(product)
    with_claude(answer: { twitter: claude_post("Hello") }) do |claude|
      service(product: product, market: nil).generate_posts([ config("twitter") ])
      claude.arguments[claude.arguments.index("--model") + 1]
    end
  end

  # Claude is off in tests unless with_claude turns it on.
  def standard_text(network, market: markets(:us))
    service(market: market).generate_posts([ config(network) ]).first
  end
end
