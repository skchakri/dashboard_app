class Admin::ProductsController < ApplicationController
  include Admin::TargetCompany

  layout "dashboard"

  MAX_IMPORT_SIZE = 10.megabytes

  before_action :set_product, only: [ :show, :edit, :update, :destroy ]

  def index
    @status_counts = @target_company.products.group(:status).count
    products = @target_company.products.search(params[:q])
    products = products.where(status: params[:status]) if Product.statuses.key?(params[:status])
    products = products.with_issue(params[:issue]) if Product::ISSUES.include?(params[:issue])
    @products = paginate(products.with_display_data.includes(:markets).order(:base_name, :id), total: products.count)
  end

  def new
    @product = @target_company.products.build(status: :active, stock_quantity: 0, track_inventory: true)
    build_listings(available: true)
  end

  def create
    @product = @target_company.products.build(product_params)

    if @product.save
      redirect_to admin_product_path(@product), notice: "#{@product.base_name} was added.", status: :see_other
    else
      build_listings
      render :new, status: :unprocessable_entity
    end
  end

  def show
    @markets = @target_company.markets.active.order(:name)
    @selected_market = @markets.find_by(id: params[:market_id])
  end

  def edit
    build_listings
  end

  def update
    if @product.update(product_params)
      redirect_to admin_product_path(@product), notice: "Changes to #{@product.base_name} were saved.", status: :see_other
    else
      build_listings
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @product.destroy
    redirect_to admin_products_path, notice: "#{@product.base_name} was deleted.", status: :see_other
  end

  def upload
    # Show upload form
  end

  def sample
    send_file Rails.root.join("db/sample_products_20.json"), type: :json, filename: "sample_products_20.json"
  end

  def import
    file = params[:json_file]
    return redirect_to(upload_admin_products_path, alert: "Choose a JSON file first.", status: :see_other) if file.blank?
    return render_import_errors([ "The file is larger than 10 MB. Split it into smaller files." ]) if file.size > MAX_IMPORT_SIZE

    rows = JSON.parse(file.read)
    return render_import_errors([ "The file has to contain a list of products, starting with [ and ending with ]." ]) unless rows.is_a?(Array)

    counts, errors = import_rows(rows)
    if errors.empty?
      redirect_to admin_products_path, notice: "Import finished: #{import_summary(counts)}.", status: :see_other
    else
      render_import_errors(errors, summary: import_summary(counts))
    end
  rescue JSON::ParserError => e
    render_import_errors([ "This isn't valid JSON. #{e.message.truncate(200)}" ])
  end

  private

  def import_rows(rows)
    counts = Hash.new(0)
    errors = []

    rows.each.with_index(1) do |row, number|
      if !row.is_a?(Hash) || row["sku"].blank?
        errors << "Product #{number}: the SKU is missing."
        next
      end

      result = ProductImportService.new(@target_company, row).call
      if result[:success]
        counts[result[:action]] += 1
      else
        errors << "Product #{number} (#{row["sku"]}): #{result[:errors].join(", ")}"
      end
    end

    [ counts, errors ]
  end

  def import_summary(counts)
    return "no products were changed" if counts.empty?

    counts.map { |action, count| "#{helpers.pluralize(count, "product")} #{action}" }.to_sentence
  end

  def render_import_errors(errors, summary: nil)
    @import_errors = errors
    @import_summary = summary
    render :upload, status: :unprocessable_entity
  end

  def set_product
    @product = @target_company.products.find(params[:id])
  end

  # One form row per market, whether or not the product is sold there yet
  def build_listings(available: false)
    listings = @product.product_markets.index_by(&:market_id)
    @listings = @target_company.markets.order(:name).map do |market|
      listings[market.id] || ProductMarket.new(market: market, available: available)
    end
  end

  def product_params
    params.require(:product).permit(
      :sku, :status, :stock_quantity, :track_inventory, :featured,
      :base_name, :base_description, :base_price, :keyword_list,
      category_ids: [],
      product_images_attributes: [ :id, :alt_text, :sort_order, :image, :image_url, :_destroy ],
      product_markets_attributes: [ :id, :market_id, :name, :description, :price, :available, :special_price, :special_price_start, :special_price_end, :_destroy ]
    )
  end
end
