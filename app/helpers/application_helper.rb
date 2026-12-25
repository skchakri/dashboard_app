module ApplicationHelper
  CURRENCY_SYMBOLS = {
    "USD" => "$", "EUR" => "€", "GBP" => "£", "CAD" => "CA$", "AUD" => "A$", "INR" => "₹", "JPY" => "¥"
  }.freeze

  def page_title
    [ content_for(:title), current_company&.name || "Dashboard App" ].compact_blank.join(" | ")
  end

  # Page heading with an optional intro, back link and actions (the block).
  def page_header(title, intro: nil, back: nil, &actions)
    content_for(:title, title) unless content_for?(:title)
    render "shared/page_header", title: title, intro: intro, back: back, actions: (capture(&actions) if actions)
  end

  # controllers: every controller whose pages belong to that section
  def nav_items
    if current_user_admin?
      [
        { label: "Overview", path: admin_dashboard_path, icon: "layout-dashboard", controllers: %w[dashboard] },
        { label: "Products", path: admin_products_path, icon: "package", controllers: %w[admin/products promotions] },
        { label: "People", path: admin_users_path, icon: "users", controllers: %w[admin/users] },
        { label: "AI costs", path: admin_cost_reports_path, icon: "chart-column", controllers: %w[admin/cost_reports] },
        { label: "AI models", path: admin_ai_models_path, icon: "sparkles", controllers: %w[admin/ai_models] }
      ]
    else
      [ { label: "Products", path: dashboard_path, icon: "package", controllers: %w[dashboard promotions] } ]
    end
  end

  # Products are priced in dollars unless a market says otherwise.
  def money(amount, currency = nil)
    code = currency.to_s.upcase
    number_to_currency(amount, unit: code.blank? ? "$" : CURRENCY_SYMBOLS.fetch(code, "#{code} "))
  end

  def cents(amount)
    number_to_currency(amount.to_i / 100.0)
  end

  # "January 6, 2027"
  def long_date(date)
    date.strftime("%B %-d, %Y")
  end

  def initial(name)
    name.to_s.first.to_s.upcase
  end
end
