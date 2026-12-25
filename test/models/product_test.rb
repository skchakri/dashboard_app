require "test_helper"

class ProductTest < ActiveSupport::TestCase
  setup do
    @laptop = products(:laptop)
    @listing = product_markets(:laptop_us)
  end

  test "price in a market is the offer while it runs, then the market price, then the base price" do
    assert_equal 999, @laptop.display_price(markets(:us))
    assert_equal 1250, @laptop.regular_price(markets(:us))
    assert_equal 1100, @laptop.display_price(markets(:uk))
    assert_equal 1300, @laptop.display_price

    @listing.update!(price: nil, special_price: nil)
    assert_equal 1300, @laptop.reload.display_price(markets(:us))
  end

  test "an offer runs from its first to its last day and needs both" do
    today = Date.current
    {
      [ today, today ] => true, [ today - 5, today - 1 ] => false, [ today + 1, today + 5 ] => false,
      [ nil, today ] => false, [ today, nil ] => false
    }.each do |(first, last), running|
      @listing.update!(special_price_start: first, special_price_end: last)
      assert_equal running, @listing.on_offer?, "#{first.inspect} to #{last.inspect}"
      assert_equal running, Product.on_offer_in(markets(:us)).exists?(@laptop.id), "scope for #{first.inspect} to #{last.inspect}"
    end
  end

  test "gives the same answers with preloaded listings" do
    preloaded = Product.with_display_data.find(@laptop.id)
    market = markets(:us)

    assert_no_queries do
      assert_equal "Professional Laptop US Edition", preloaded.display_name(market)
      assert_equal 999, preloaded.display_price(market)
    end
  end

  test "falls back to the base name and description when a market has none" do
    assert_equal "Professional Laptop", @laptop.display_name(markets(:uk))
    assert_equal "Built for long working days.", @laptop.display_description(markets(:uk))
  end

  test "keywords can be edited as one line" do
    @laptop.update!(keyword_list: " business,  light weight , Business ")

    assert_equal "business, light weight", @laptop.reload.keyword_list
  end

  test "images are numbered in the order they're added" do
    @laptop.update!(product_images_attributes: [ { image_url: "https://example.com/2.jpg" }, { image_url: "https://example.com/3.jpg" } ])

    assert_equal [ 1, 2, 3 ], @laptop.product_images.reload.pluck(:sort_order)
  end

  test "prices keep their cents" do
    listing = @laptop.product_markets.first
    @laptop.update!(base_price: "19.99")
    listing.update!(price: "18.49", special_price: "15.75")

    assert_equal BigDecimal("19.99"), @laptop.reload.base_price
    assert_equal [ BigDecimal("18.49"), BigDecimal("15.75") ], [ listing.reload.price, listing.special_price ]
  end
end
