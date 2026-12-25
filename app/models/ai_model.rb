# Which model writes a company's posts.
class AiModel < ApplicationRecord
  # The ids are Claude Code's own short names. Each one means the newest version, so none of them expires.
  TEXT_MODELS = [
    { id: "opus", name: "Claude Opus", description: "The most capable, and uses the most of your plan" },
    { id: "sonnet", name: "Claude Sonnet", description: "Writes well and uses less of your plan" },
    { id: "haiku", name: "Claude Haiku", description: "For simple posts, and uses the least of your plan" }
  ].freeze
  DEFAULT_TEXT_MODEL = "opus"

  belongs_to :company

  # The company's choice, or the default when that model is no longer offered.
  def self.text_model_for(company)
    saved = find_by(company: company)&.generative_model
    TEXT_MODELS.pluck(:id).include?(saved) ? saved : DEFAULT_TEXT_MODEL
  end
end
