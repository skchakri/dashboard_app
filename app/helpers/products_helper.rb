module ProductsHelper
  STATUS_BADGES = {
    "active" => [ "Active", "badge-ok", "circle-check" ],
    "inactive" => [ "Inactive", "badge-neutral", "circle-pause" ],
    "discontinued" => [ "Discontinued", "badge-neutral", "circle-x" ]
  }.freeze

  ISSUE_LABELS = {
    "low_stock" => "Low stock",
    "without_images" => "No image",
    "not_sold_anywhere" => "Not sold anywhere"
  }.freeze

  def status_badge(product)
    label, style, icon_name = STATUS_BADGES.fetch(product.status.to_s) { return }
    tag.span(safe_join([ icon(icon_name, size: 14), label ]), class: "badge #{style}")
  end

  def stock_label(product)
    return tag.span("Not tracked", class: "text-muted") unless product.track_inventory?
    return number_with_delimiter(product.stock_quantity) unless product.low_stock?

    tag.span(safe_join([ icon("triangle-alert", size: 14), "#{product.stock_quantity} left" ]), class: "badge badge-warn")
  end

  # Uploaded file first, then the address from an import.
  def product_image_src(image)
    return unless image

    image.image.attached? ? url_for(image.image) : image.image_url.presence
  end

  # The shelf tag: ink for the regular price, yellow while an offer runs.
  def price_ticket(product, market = nil, css: nil)
    on_offer = product.on_offer_in?(market)
    price = safe_join([ (tag.span("Offer price ", class: "sr-only") if on_offer), money(product.display_price(market), market&.currency) ].compact)
    tag.span(price, class: class_names("ticket", css, "ticket-offer": on_offer))
  end

  def offer_period(listing)
    "#{long_date(listing.special_price_start)} to #{long_date(listing.special_price_end)}"
  end
end
