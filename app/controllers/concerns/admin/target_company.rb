# Decides which company an admin page works on.
#
# Admins belong to one company and only ever see that one. The exception is the "default"
# company, whose admins manage all the others: they choose a company first, and the choice
# then travels with every link on the page as company_id.
module Admin::TargetCompany
  extend ActiveSupport::Concern

  included do
    before_action :require_admin!
    before_action :set_target_company
    helper_method :manages_all_companies?
  end

  def default_url_options
    return super unless @target_company && manages_all_companies?

    super.merge(company_id: @target_company.id)
  end

  private

  def manages_all_companies?
    current_company&.subdomain == "default"
  end

  def set_target_company
    return @target_company = current_company unless manages_all_companies?

    @companies = Company.where.not(subdomain: "default").order(:name)
    @target_company = @companies.find_by(id: params[:company_id])
    render "admin/shared/choose_company", formats: :html unless @target_company
  end
end
