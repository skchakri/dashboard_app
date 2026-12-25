class Admin::CostReportsController < ApplicationController
  include Admin::TargetCompany

  layout "dashboard"

  DATE_RANGES = {
    "7_days" => "Last 7 days",
    "30_days" => "Last 30 days",
    "90_days" => "Last 90 days",
    "current_month" => "This month",
    "last_month" => "Last month"
  }.freeze

  before_action :set_date_range

  def index
    logs = AiUsageLog.for_company(@target_company).by_date_range(@start_date, @end_date)

    @totals = usage_totals(logs)
    @daily_costs = daily_costs(logs)
    @model_usage = logs
      .group(:ai_model, :model_type)
      .select("ai_model, model_type, COUNT(*) as request_count, SUM(cost_cents) as total_cost_cents")
      .order("total_cost_cents DESC")

    @user_usage = paginate(logs.usage_by_user, total: logs.distinct.count(:user_id))
  end

  def user_details
    @user = @target_company.users.find_by(id: params[:user_id])
    return redirect_to admin_cost_reports_path, alert: "That person isn't in #{@target_company.name}." unless @user

    logs = AiUsageLog.for_company(@target_company).for_user(@user).by_date_range(@start_date, @end_date)
    @totals = usage_totals(logs)
    @usage_logs = paginate(logs.recent, per_page: 50)
  end

  def export
    # Get all usage data for export
    @usage_data = AiUsageLog.for_company(@target_company)
      .by_date_range(@start_date, @end_date)
      .includes(:user)
      .recent

    respond_to do |format|
      format.csv do
        headers["Content-Disposition"] = "attachment; filename=\"ai_usage_report_#{@target_company.subdomain}_#{Date.current}.csv\""
        headers["Content-Type"] = "text/csv"
      end
    end
  end

  private

  def set_date_range
    @date_range = DATE_RANGES.key?(params[:date_range]) ? params[:date_range] : "30_days"
    @start_date, @end_date = calculate_date_range(@date_range)
  end

  def usage_totals(logs)
    {
      cost_cents: logs.sum(:cost_cents),
      requests: logs.count,
      text_requests: logs.text_generation.count,
      image_requests: logs.image_generation.count,
      input_tokens: logs.sum(:input_tokens),
      output_tokens: logs.sum(:output_tokens)
    }
  end

  # Cost per day, with days that had no usage filled in as zero
  def daily_costs(logs)
    costs = logs.group("DATE(created_at)").sum(:cost_cents).transform_keys(&:to_date)
    (@start_date.to_date..@end_date.to_date).index_with { |date| costs.fetch(date, 0) }
  end

  def calculate_date_range(range)
    case range
    when "7_days"
      [ 6.days.ago.beginning_of_day, Time.current ]
    when "90_days"
      [ 89.days.ago.beginning_of_day, Time.current ]
    when "current_month"
      [ Time.current.beginning_of_month, Time.current ]
    when "last_month"
      [ 1.month.ago.beginning_of_month, 1.month.ago.end_of_month ]
    else
      [ 29.days.ago.beginning_of_day, Time.current ]
    end
  end
end
