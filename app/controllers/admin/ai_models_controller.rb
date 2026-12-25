class Admin::AiModelsController < ApplicationController
  include Admin::TargetCompany

  layout "dashboard"

  def index
    @text_model = AiModel.text_model_for(@target_company)

    saved = AiModel.find_by(company: @target_company)&.generative_model
    @retired_text_model = saved unless saved.nil? || saved == @text_model

    @plan = ClaudeCode.plan
  rescue ClaudeCode::Error => error
    @problem = error.message
  end

  def update
    model = params.dig(:ai_models, :generative_model)

    if AiModel::TEXT_MODELS.pluck(:id).include?(model)
      AiModel.find_or_initialize_by(company: @target_company).update!(generative_model: model)
      Rails.logger.info "AI model updated for #{@target_company.subdomain}: #{model}"
      redirect_to admin_ai_models_path, notice: "AI model saved. New posts use it from now on.", status: :see_other
    else
      redirect_to admin_ai_models_path, alert: "Choose a model from the list.", status: :see_other
    end
  end
end
