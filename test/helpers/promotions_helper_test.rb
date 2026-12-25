require "test_helper"

class PromotionsHelperTest < ActionView::TestCase
  test "joins up hashtags that networks would cut short" do
    assert_equal %w[acmelaptop001 unitedstates café], post_hashtags(hashtags: [ "acme-laptop-001", "#united states", "café", " ", "café" ])
    assert_empty post_hashtags(hashtags: nil)
  end
end
