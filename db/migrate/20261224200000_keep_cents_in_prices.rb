# Without a scale these columns hold whole numbers, so a price of 19.99 was saved as 19.
class KeepCentsInPrices < ActiveRecord::Migration[7.2]
  PRICES = { products: [ :base_price ], product_markets: [ :price, :special_price ] }.freeze

  def up
    each_price { |table, column| change_column table, column, :decimal, precision: 10, scale: 2 }
  end

  def down
    each_price { |table, column| change_column table, column, :decimal, precision: 10 }
  end

  private

  def each_price
    PRICES.each { |table, columns| columns.each { |column| yield table, column } }
  end
end
