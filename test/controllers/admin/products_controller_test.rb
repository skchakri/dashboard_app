require "test_helper"

class Admin::ProductsControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as users(:acme_admin)
    @product = products(:laptop)
  end

  test "lists only the company's products" do
    get admin_products_path

    assert_response :success
    assert_select "tbody tr", 3
    assert_no_match "Office Router", response.body
  end

  test "searches by name, SKU and local name, treating wildcards as text" do
    { "laptop" => 1, "kettle_100%" => 1, "us edition" => 1, "%" => 1, "toaster" => 0 }.each do |query, matches|
      get admin_products_path(q: query)
      assert_select "tbody tr", { count: matches }, "searching for #{query.inspect}"
    end
  end

  test "filters by status and by problem" do
    get admin_products_path(status: "discontinued")
    assert_select "tbody tr", 1
    assert_select "tbody", /Retired Radio/

    Product::ISSUES.each do |issue|
      get admin_products_path(issue: issue)
      assert_select "tbody tr", { count: 1 }, issue
      assert_select "tbody", /Copper Kettle/
    end
  end

  test "splits long lists into pages and keeps the filters" do
    30.times { |n| companies(:acme).products.create!(sku: "BULK-#{n}", base_name: "Bulk #{n}", base_price: 5, stock_quantity: 20) }

    get admin_products_path(q: "bulk")
    assert_select "tbody tr", 25
    assert_select "a[rel=next][href*='q=bulk']"

    get admin_products_path(q: "bulk", page: 99)
    assert_select "tbody tr", 5
  end

  test "adds a product with its markets, keywords and image" do
    get new_admin_product_path
    assert_response :success

    assert_difference "Product.count", 1 do
      post admin_products_path, params: { product: {
        sku: "MUG-1", status: "active", stock_quantity: 12, track_inventory: "1", base_name: "Enamel Mug", base_price: "18",
        keyword_list: "mug, camping , Mug,", category_ids: [ "", categories(:home).id ],
        product_markets_attributes: {
          "1" => { market_id: markets(:us).id, available: "1", price: "" },
          "2" => { market_id: markets(:uk).id, available: "0", price: "" }
        },
        product_images_attributes: {
          "1" => { image_url: "https://example.com/mug.jpg", alt_text: "Mug" },
          "2" => { image_url: "", alt_text: "Never filled in" }
        }
      } }
    end

    mug = Product.find_by!(sku: "MUG-1")
    assert_redirected_to admin_product_path(mug)
    assert_equal companies(:acme), mug.company
    assert_equal [ markets(:us) ], mug.markets
    assert_equal "mug, camping", mug.keyword_list
    assert_equal [ [ "https://example.com/mug.jpg", 1 ] ], mug.product_images.pluck(:image_url, :sort_order)
  end

  test "explains what's wrong next to the field and keeps what was typed" do
    assert_no_difference "Product.count" do
      post admin_products_path, params: { product: { sku: "", base_name: "Half finished", base_price: "0", stock_quantity: "1", status: "active" } }
    end

    assert_response :unprocessable_entity
    assert_select "[role=alert]", /wasn't saved/
    assert_select "input[name='product[sku]'][aria-invalid=true][aria-describedby=product_sku_error]"
    assert_select "#product_sku_error", /can't be blank/
    assert_select "input[name='product[base_name]'][value='Half finished']"
  end

  test "the edit form shows real availability and can turn a market off" do
    get edit_admin_product_path(@product)
    available = ->(market) { "input[type=checkbox][name='product[product_markets_attributes][#{market.id}][available]']" }
    assert_select "#{available.(markets(:us))}[checked]", 1
    assert_select "#{available.(markets(:uk))}[checked]", 0

    patch admin_product_path(@product), params: { product: {
      keyword_list: "portable, quiet",
      product_markets_attributes: { markets(:us).id => { id: product_markets(:laptop_us).id, market_id: markets(:us).id, available: "0" } }
    } }

    assert_redirected_to admin_product_path(@product)
    assert_not product_markets(:laptop_us).reload.available
    assert_equal %w[portable quiet], @product.product_keywords.pluck(:keyword).sort
  end

  test "removes an image" do
    patch admin_product_path(@product), params: { product: { product_images_attributes: { "0" => { id: product_images(:laptop_front).id, _destroy: "1" } } } }

    assert_empty @product.product_images.reload
  end

  test "shows a product in general and in one market" do
    get admin_product_path(@product)
    assert_response :success
    assert_select "h1", "Professional Laptop"
    assert_select ".ticket", "$1,300.00"

    get admin_product_path(@product, market_id: markets(:us).id)
    assert_select "h1", "Professional Laptop US Edition"
    assert_select ".ticket-offer", /\$999\.00/

    get admin_product_path(@product, market_id: markets(:uk).id)
    assert_select ".ticket", "£1,100.00"
    assert_select ".badge", /Not sold in United Kingdom/
  end

  test "deletes a product" do
    assert_difference("Product.count", -1) { delete admin_product_path(@product) }
    assert_redirected_to admin_products_path
  end

  test "can't open, change or delete another company's product" do
    router = products(:tech_router)

    get admin_product_path(router)
    assert_response :not_found
    patch admin_product_path(router), params: { product: { base_name: "Hijacked" } }
    assert_response :not_found
    assert_no_difference("Product.count") { delete admin_product_path(router) }
    assert_equal "Office Router", router.reload.base_name
  end

  test "is for admins" do
    delete logout_path
    sign_in_as users(:acme_user)
    get admin_products_path

    assert_redirected_to dashboard_path
  end

  test "imports the sample file it offers for download" do
    get sample_admin_products_path
    assert_response :success
    rows = JSON.parse(response.body)

    import response.body
    assert_redirected_to admin_products_path
    assert_equal rows.size, companies(:acme).products.where(sku: rows.pluck("sku")).count
    assert_match "product", flash[:notice]
  end

  test "lists the rows that couldn't be imported and keeps the rest" do
    import [ { sku: "OK-1", base_name: "Fine", base_price: 5, stock_quantity: 1 }, { base_name: "No SKU" }, { sku: "BAD-1", base_price: -1 } ].to_json

    assert_response :unprocessable_entity
    assert_select "[role=alert]", /2 problems in this file/
    assert_select "[role=alert]", /1 product created/
    assert_select "[role=alert] li", 2
    assert companies(:acme).products.exists?(sku: "OK-1")
  end

  test "explains files that can't be read" do
    get upload_admin_products_path
    assert_response :success

    import "not json"
    assert_select "[role=alert]", /isn't valid JSON/

    import '{"sku": "ONE"}'
    assert_select "[role=alert]", /list of products/

    post import_admin_products_path
    assert_redirected_to upload_admin_products_path
  end

  test "a tampered form can't attach another company's market or category" do
    other_category = companies(:tech).categories.create!(name: "Secret range")

    [ { category_ids: [ other_category.id ] }, { product_markets_attributes: [ { market_id: markets(:tech_us).id, available: "1" } ] } ].each do |attributes|
      patch admin_product_path(products(:laptop)), params: { product: attributes }

      assert_response :unprocessable_entity
      assert_no_match(/Secret range/, response.body)
    end

    laptop = products(:laptop).reload
    assert_empty laptop.categories.where(company: companies(:tech))
    assert_empty laptop.markets.where(company: companies(:tech))
  end

  private

  def import(content)
    file = Rack::Test::UploadedFile.new(StringIO.new(content), "application/json", original_filename: "products.json")
    post import_admin_products_path, params: { json_file: file }
  end
end
