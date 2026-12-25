class Admin::UsersController < ApplicationController
  include Admin::TargetCompany

  layout "dashboard"
  before_action :check_rate_limit, only: [ :create, :destroy ]

  def index
    @new_user = User.new
    load_users
  end

  def new
    redirect_to admin_users_path(add: true)
  end

  def create
    @new_user = @target_company.users.build(user_params)

    if @new_user.save
      redirect_to admin_users_path, notice: "#{@new_user.email} can now sign in.", status: :see_other
    else
      load_users
      render :index, status: :unprocessable_entity
    end
  end

  def destroy
    user = @target_company.users.find(params[:id])

    if user == current_user
      redirect_to admin_users_path, alert: "You can't delete your own account.", status: :see_other
    elsif user.destroy
      redirect_to admin_users_path, notice: "#{user.email} was deleted.", status: :see_other
    else
      redirect_to admin_users_path, alert: "#{user.email} can't be deleted because their AI usage is part of the cost reports.", status: :see_other
    end
  end

  private

  def load_users
    @users = @target_company.users.includes(:market).with_attached_profile_picture.order(role: :desc, email: :asc)
  end

  def user_params
    params.require(:user).permit(:email, :password, :password_confirmation, :role)
  end

  def check_rate_limit
    # Simple rate limiting: max 10 user operations per minute per admin
    rate_limit_key = "admin_user_ops_#{current_user.id}"
    current_count = Rails.cache.read(rate_limit_key) || 0

    if current_count >= 10
      redirect_to admin_users_path, alert: "That's a lot of changes in one minute. Wait a moment, then try again.", status: :see_other
      return
    end

    Rails.cache.write(rate_limit_key, current_count + 1, expires_in: 1.minute)
  end
end
