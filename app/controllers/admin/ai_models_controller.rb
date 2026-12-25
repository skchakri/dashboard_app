class Admin::AiModelsController < ApplicationController
  include Admin::TargetCompany

  layout "dashboard"

  def index
    @text_model = AiModel.text_model_for(@target_company)
    @image_model = AiModel.image_model_for(@target_company)

    saved = AiModel.find_by(company: @target_company)&.generative_model
    @retired_text_model = saved unless saved.nil? || saved == @text_model
  end

  def update
    settings = ai_model_params

    if offered?(settings)
      AiModel.find_or_initialize_by(company: @target_company).update!(settings)
      Rails.logger.info "AI model settings updated for #{@target_company.subdomain}: #{settings.to_h}"
      redirect_to admin_ai_models_path, notice: "AI models saved. New posts use them from now on.", status: :see_other
    else
      redirect_to admin_ai_models_path, alert: "Choose a model from the list.", status: :see_other
    end
  end

  private

  def offered?(settings)
    offered = {
      "generative_model" => AiModel::TEXT_MODELS.pluck(:id),
      "image_model" => AiModel::IMAGE_MODELS.pluck(:id) + [ AiModel::NO_IMAGE_MODEL ]
    }
    settings.present? && settings.to_h.all? { |setting, model| offered[setting].include?(model) }
  end

  def ai_model_params
    params.fetch(:ai_models, {}).permit(:generative_model, :image_model)
  end
end
