class SessionsController < ApplicationController
  skip_before_action :authenticate_user!, only: [ :new, :create, :destroy ]
  before_action :choose_company_first, only: [ :new, :create ]
  before_action :check_login_rate_limit, only: [ :create ]

  def new
    redirect_to dashboard_path if authenticated?
  end

  def create
    user = current_company.users.find_by(email: params[:email].to_s.strip.downcase)
    return render_form("That email and password don't match an account at #{current_company.name}. Check both and try again.") unless user&.authenticate(params[:password])

    session[:user_id] = user.id
    redirect_to dashboard_path, status: :see_other
  end

  def destroy
    session.delete(:user_id)
    redirect_to login_path, notice: "You're signed out.", status: :see_other
  end

  private

  # A session belongs to one address, so everyone signs in at their company's own.
  def choose_company_first
    redirect_to main_url unless current_company
  end

  def render_form(message, status: :unprocessable_entity)
    flash.now[:alert] = message
    render :new, status: status
  end

  def check_login_rate_limit
    # Rate limit: max 5 login attempts per IP per minute
    rate_limit_key = "login_attempts_#{request.remote_ip}"
    current_count = Rails.cache.read(rate_limit_key) || 0
    return render_form("Too many attempts. Wait a minute, then try again.", status: :too_many_requests) if current_count >= 5

    Rails.cache.write(rate_limit_key, current_count + 1, expires_in: 1.minute)
  end
end
