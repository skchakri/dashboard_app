require "test_helper"

class ProductImportServiceTest < ActiveSupport::TestCase
  test "stock is tracked unless the file says otherwise" do
    row = { "sku" => "GIFT-CARD", "base_name" => "Gift card", "base_price" => 25 }

    assert import(row).track_inventory?
    assert_not import(row.merge("sku" => "GIFT-CARD-2", "track_inventory" => false)).track_inventory?
  end

  private

  def import(row)
    ProductImportService.new(companies(:acme), row).call.fetch(:product)
  end
end
