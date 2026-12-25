class DashboardController < ApplicationController
  layout "dashboard"
  before_action :require_admin!, only: [ :admin ]

  AI_PERIOD = 30.days

  def index
    return redirect_to admin_dashboard_path if current_user_admin?

    @user_market = current_user.market || current_company.markets.active.first
    available = @user_market ? current_company.products.sold_in(@user_market) : current_company.products.active

    @available_count = available.count
    @offer_count = @user_market ? available.on_offer_in(@user_market).count : 0
    @categories = current_company.categories.joins(:products).merge(available).distinct.order(:name)

    products = available.search(params[:q])
    products = products.in_category(params[:category]) if params[:category].present?
    products = products.on_offer_in(@user_market) if params[:offer].present? && @user_market
    @products = paginate(products.with_display_data.order(featured: :desc, base_name: :asc), per_page: 24, total: products.count)
  end

  def admin
    products = current_company.products
    @product_count = products.count
    @active_count = products.active.count
    @people_count = current_company.users.count
    @admin_count = current_company.users.admin.count
    @issues = Product::ISSUES.index_with { |issue| products.with_issue(issue).count }
    @low_stock_products = products.low_stock.with_display_data.order(:stock_quantity, :base_name).limit(5)

    usage = AiUsageLog.for_company(current_company)
    @ai_cost_cents = usage.where(created_at: AI_PERIOD.ago..).sum(:cost_cents)
    @previous_ai_cost_cents = usage.where(created_at: (AI_PERIOD * 2).ago...AI_PERIOD.ago).sum(:cost_cents)
    @recent_usage = usage.recent.includes(:user).limit(6)
  end
end
