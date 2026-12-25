class ProductMarket < ApplicationRecord
  belongs_to :product
  belongs_to :market

  # An offer needs a price and both dates, and runs from the first to the last day inclusive
  scope :on_offer, -> {
    where.not(special_price: nil)
      .where(special_price_start: ..Date.current)
      .where(special_price_end: Date.current..)
  }

  def on_offer?
    special_price.present? &&
      special_price_start.present? && special_price_start <= Date.current &&
      special_price_end.present? && special_price_end >= Date.current
  end
end
