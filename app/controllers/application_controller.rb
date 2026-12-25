class ApplicationController < ActionController::Base
  include Paginatable

  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  # Disabled in development to avoid compatibility issues
  allow_browser versions: :modern unless Rails.env.development?

  before_action :set_current_company
  before_action :authenticate_user!

  private

  def set_current_company
    return if company_subdomain.blank?

    @current_company = Company.find_by(subdomain: company_subdomain)
    redirect_to main_url, allow_other_host: true unless @current_company
  end

  # "acme" in acme.example.com, acme.lvh.me and acme.localhost. Nothing on the main domain.
  def company_subdomain
    # The two local development domains don't have the usual number of parts, so split them by hand
    local_domain = %w[localhost lvh.me].find { |domain| request.host == domain || request.host.end_with?(".#{domain}") }
    return request.subdomain unless local_domain

    request.host.delete_suffix(local_domain).split(".").first
  end

  def current_company
    @current_company
  end
  helper_method :current_company

  def current_user
    return nil unless session[:user_id] && current_company
    @current_user ||= current_company.users.find_by(id: session[:user_id])
  end
  helper_method :current_user

  def authenticated?
    !!current_user
  end
  helper_method :authenticated?

  def authenticate_user!
    redirect_to login_path unless authenticated?
  end

  def current_user_admin?
    current_user&.admin?
  end
  helper_method :current_user_admin?

  def require_admin!
    redirect_to dashboard_path unless current_user_admin?
  end

  # The address without a company, where people choose one. Works on any domain and port.
  def main_url
    "#{request.protocol}#{main_host_with_port}/"
  end
  helper_method :main_url

  def company_url(company, path = "/login")
    "#{request.protocol}#{company.subdomain}.#{main_host_with_port}#{path}"
  end
  helper_method :company_url

  def main_host_with_port
    request.host_with_port.delete_prefix("#{company_subdomain}.")
  end
end
