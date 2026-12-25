require "test_helper"

class PromotionsHelperTest < ActionView::TestCase
  test "turns generated HTML into the text that gets posted" do
    html = "<p>Fish &amp; chips <strong>tonight</strong>!</p><p>Line<br>break</p>\n\n\n<span style='color: red'>Bye</span><script>x</script>"

    assert_equal "Fish & chips tonight!\nLine\nbreak\n\nByex", plain_post_text(html)
  end

  test "joins up hashtags that networks would cut short" do
    assert_equal %w[acmelaptop001 unitedstates café], post_hashtags(hashtags: [ "acme-laptop-001", "#united states", "café", " ", "café" ])
    assert_empty post_hashtags(hashtags: nil)
  end
end
