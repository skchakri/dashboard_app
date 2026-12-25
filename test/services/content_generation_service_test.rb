require "test_helper"

class ContentGenerationServiceTest < ActiveSupport::TestCase
  NETWORKS = %w[facebook instagram twitter linkedin].freeze

  test "writes with the model chosen on the AI models page" do
    assert_equal "gpt-4o-mini", model_for(products(:laptop))

    AiModel.create!(company: companies(:acme), generative_model: "gpt-4o", image_model: "disabled")
    assert_equal "gpt-4o", model_for(products(:laptop))
    assert_equal "gpt-4o-mini", model_for(products(:tech_router))
  end

  test "writes with the default when the chosen model no longer exists" do
    AiModel.create!(company: companies(:acme), generative_model: "gpt-3.5-turbo", image_model: "dall-e-3")

    assert_equal "gpt-4o-mini", model_for(products(:laptop))
  end

  test "template posts show the price the way people write it" do
    NETWORKS.each { |network| assert_includes template_post(network)[:content], "$999.00", network }
    assert_includes template_post("facebook", market: markets(:uk))[:content], "£1,100.00"
  end

  test "template posts only promise an offer while one runs" do
    with_offer = template_post("facebook")
    assert_match "Special price", with_offer[:content]
    assert_match "Special Offer", with_offer[:title]

    without_offer = template_post("facebook", market: markets(:uk))
    assert_no_match(/special/i, without_offer[:content])
    assert_no_match(/special/i, without_offer[:title])
  end

  test "template hashtags survive on every network" do
    NETWORKS.each do |network|
      post = template_post(network)
      assert_includes post[:content], "#laptop001 ", network
      assert_equal "laptop001", post[:hashtags].first
      assert(post[:hashtags].all? { |hashtag| hashtag.match?(/\A[\p{L}\p{N}_]+\z/) }, post[:hashtags].inspect)
    end
  end

  private

  def service(product: products(:laptop), market: markets(:us))
    ContentGenerationService.new(product: product, market: market, audience_type: "professionals", message_tone: "friendly")
  end

  def model_for(product)
    service(product: product, market: nil).instance_variable_get(:@generative_model)
  end

  def template_post(network, market: markets(:us))
    service(market: market).generate_content_for_platform({ platform: network, max_chars: 2200 })
  end
end
