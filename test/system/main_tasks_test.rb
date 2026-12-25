require "application_system_test_case"

# The main tasks in a real browser. These notice what the other tests can't: scripts that don't load.
class MainTasksTest < ApplicationSystemTestCase
  test "finding a product and writing a post for it" do
    sign_in_as users(:acme_user)
    fill_in "Search by name or SKU", with: "laptop"
    assert_no_text "Copper Kettle"
    assert_current_path "/dashboard?q=laptop"

    click_on "Create post"
    choose "Instagram", allow_label_click: true
    click_on "Create post"

    fill_in "Instagram text", with: "Fresh from our workshop"
    assert_text "23 of 2,200 characters"
    assert_text "Fresh from our workshop", count: 1 # in the preview: a field's own value isn't text

    click_on "Write another version"
    within("dialog[open]") { click_on "Cancel" }
    assert_field "Instagram text", with: "Fresh from our workshop"
  end

  test "having Claude write a post, then another version" do
    sign_in_as users(:acme_user)
    visit promote_product_path(products(:laptop))
    choose "X (Twitter)", allow_label_click: true

    with_claude(answer: { twitter: claude_post("First idea\n\n#Laptop") }) { click_on("Create post").then { assert_text "Your post is ready" } }
    assert_field "X (Twitter) text", with: "First idea\n\n#Laptop"
    assert_no_text "standard text"

    with_claude(answer: { twitter: claude_post("Second idea", headline: "Fresh start") }) do
      click_on "Write another version"
      assert_field "X (Twitter) text", with: "Second idea"
      assert_text "Headline idea: Fresh start"
    end

    with_claude(output: claude_error("You've hit your session limit · resets 3:45pm")) do
      click_on "Write another version"
      assert_text "You've hit your session limit · resets 3:45pm"
      assert_field "X (Twitter) text", with: "Second idea"
    end
  end

  test "deleting a product only after confirming" do
    sign_in_as users(:acme_admin)
    visit admin_products_path

    click_on "Delete Copper Kettle"
    within("dialog[open]") { click_on "Cancel" }
    assert_no_selector "dialog[open]"
    assert_text "Copper Kettle"

    click_on "Delete Copper Kettle"
    within("dialog[open]") { click_on "Delete" }
    assert_text "Copper Kettle was deleted"
    assert_not Product.exists?(base_name: "Copper Kettle")
  end

  test "opening the menu on a phone" do
    sign_in_as users(:acme_admin)
    page.current_window.resize_to(390, 800)

    click_on "Open menu"
    within("dialog[open]") { click_on "People" }
    assert_selector "h1", text: "People"
    assert_no_selector "dialog[open]"
  end
end
