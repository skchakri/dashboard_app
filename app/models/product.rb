class Product < ApplicationRecord
  LOW_STOCK_THRESHOLD = 10

  # Problems an admin should fix, each backed by the scope of the same name
  ISSUES = %w[low_stock without_images not_sold_anywhere].freeze

  belongs_to :company

  has_many :product_markets, dependent: :destroy
  has_many :markets, through: :product_markets
  has_many :product_categories, dependent: :destroy
  has_many :categories, through: :product_categories
  has_many :product_images, -> { order(:sort_order) }, dependent: :destroy
  has_many :product_keywords, dependent: :destroy

  # Rows left untouched in the product form are not worth a record
  accepts_nested_attributes_for :product_markets, allow_destroy: true, reject_if: ->(attributes) {
    attributes["id"].blank? && attributes["available"] != "1" && attributes.values_at("price", "special_price", "name", "description").all?(&:blank?)
  }
  accepts_nested_attributes_for :product_keywords, allow_destroy: true
  accepts_nested_attributes_for :product_images, allow_destroy: true, reject_if: ->(attributes) {
    attributes["id"].blank? && attributes["image"].blank? && attributes["image_url"].blank?
  }

  enum :status, { active: 0, inactive: 1, discontinued: 2 }

  validates :sku, presence: true, uniqueness: { scope: :company_id }
  validates :base_name, presence: true
  validates :base_price, presence: true, numericality: { greater_than: 0 }
  validates :stock_quantity, presence: true, numericality: { greater_than_or_equal_to: 0 }
  validate :stays_within_its_company

  scope :featured, -> { where(featured: true) }
  scope :available, -> { where(status: :active) }

  scope :sold_in, ->(market) { active.where(id: ProductMarket.where(market: market, available: true).select(:product_id)) }
  scope :on_offer_in, ->(market) { where(id: ProductMarket.where(market: market).on_offer.select(:product_id)) }
  scope :in_category, ->(category) { where(id: ProductCategory.where(category: category).select(:product_id)) }

  scope :low_stock, -> { active.where(track_inventory: true, stock_quantity: ..LOW_STOCK_THRESHOLD) }
  scope :without_images, -> { active.where.not(id: ProductImage.select(:product_id)) }
  scope :not_sold_anywhere, -> { active.where.not(id: ProductMarket.where(available: true).select(:product_id)) }

  scope :with_display_data, -> { includes(:product_markets, :categories, product_images: { image_attachment: :blob }) }

  # Matches the SKU, the base name, and the names used in individual markets
  scope :search, ->(query) {
    next all if query.blank?

    pattern = "%#{sanitize_sql_like(query.strip.downcase, "!")}%"
    local_names = ProductMarket.where("LOWER(name) LIKE ? ESCAPE '!'", pattern)

    where("LOWER(products.base_name) LIKE :pattern ESCAPE '!' OR LOWER(products.sku) LIKE :pattern ESCAPE '!'", pattern: pattern)
      .or(where(id: local_names.select(:product_id)))
  }

  def self.with_issue(issue)
    case issue
    when "low_stock" then low_stock
    when "without_images" then without_images
    when "not_sold_anywhere" then not_sold_anywhere
    else none
    end
  end

  # What this product is called and costs in one market. Uses preloaded rows when it can.
  def listing_in(market)
    return unless market

    if product_markets.loaded?
      product_markets.detect { |listing| listing.market_id == market.id }
    else
      product_markets.find_by(market: market)
    end
  end

  def display_name(market = nil)
    listing_in(market)&.name.presence || base_name
  end

  def display_description(market = nil)
    listing_in(market)&.description.presence || base_description
  end

  def display_price(market = nil)
    listing = listing_in(market)
    listing&.on_offer? ? listing.special_price : regular_price(market)
  end

  def regular_price(market = nil)
    listing_in(market)&.price || base_price
  end

  def on_offer_in?(market)
    listing_in(market)&.on_offer? || false
  end

  def available_in_market?(market)
    listing_in(market)&.available || false
  end

  def low_stock?
    active? && track_inventory? && stock_quantity <= LOW_STOCK_THRESHOLD
  end

  # Keywords as one comma-separated line, which is how the product form edits them
  def keyword_list
    product_keywords.reject(&:marked_for_destruction?).map(&:keyword).join(", ")
  end

  def keyword_list=(value)
    wanted = value.to_s.split(",").map(&:squish).reject(&:blank?).uniq(&:downcase)

    product_keywords.each { |record| record.mark_for_destruction unless wanted.include?(record.keyword) }
    (wanted - product_keywords.map(&:keyword)).each { |keyword| product_keywords.build(keyword: keyword) }
  end

  private

  # The ids come from a form, so an altered one could point at another company's data.
  def stays_within_its_company
    related = categories + product_markets.map(&:market)
    return if related.compact.all? { |record| record.company_id == company_id }

    errors.add(:base, "Choose categories and markets that belong to this company")
  end
end
