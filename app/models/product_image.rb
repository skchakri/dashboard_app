class ProductImage < ApplicationRecord
  belongs_to :product

  has_one_attached :image

  before_validation :append_to_product, on: :create

  validates :sort_order, presence: true, numericality: { greater_than: 0 }
  # Image validation is optional to allow URL-based imports
  # validates :image, presence: true

  scope :ordered, -> { order(:sort_order) }

  private

  def append_to_product
    self.sort_order ||= (product&.product_images&.filter_map(&:sort_order)&.max || 0) + 1
  end
end
