require "test_helper"

class ApplicationHelperTest < ActionView::TestCase
  include ChartsHelper

  test "formats money for the market's currency" do
    assert_equal "$1,299.99", money(1299.99)
    assert_equal "£5.00", money(5, "gbp")
    assert_equal "SEK 5.00", money(5, "SEK")
  end

  test "rounds chart axes up to a clean number" do
    assert_equal({ 0 => 1, 1 => 1, 7 => 10, 10 => 10, 42 => 50, 120 => 200 }, [ 0, 1, 7, 10, 42, 120 ].index_with { |value| axis_max(value) })
  end
end
