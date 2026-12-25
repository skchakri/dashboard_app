class AiModel < ApplicationRecord
  # Only models that still work. OpenAI announces shutdowns at
  # https://developers.openai.com/api/docs/deprecations
  TEXT_MODELS = [
    { id: "gpt-4o", name: "GPT-4o", description: "Writes the best posts and costs the most", ends_on: Date.new(2027, 1, 14) },
    { id: "gpt-4o-mini", name: "GPT-4o Mini", description: "Fast and cheap, good enough for most posts", ends_on: Date.new(2027, 1, 14) }
  ].freeze
  DEFAULT_TEXT_MODEL = "gpt-4o-mini"

  # Nothing to offer right now: OpenAI has shut down DALL-E 2, DALL-E 3 and gpt-image-1, and Imagen
  # needs a Google key this app has no setting for. A model added here appears on the AI models page.
  IMAGE_MODELS = [].freeze
  NO_IMAGE_MODEL = "disabled"

  belongs_to :company

  # The company's choice, or the default when that model no longer exists.
  def self.text_model_for(company)
    saved = find_by(company: company)&.generative_model
    TEXT_MODELS.pluck(:id).include?(saved) ? saved : DEFAULT_TEXT_MODEL
  end

  def self.image_model_for(company)
    saved = find_by(company: company)&.image_model
    IMAGE_MODELS.pluck(:id).include?(saved) ? saved : NO_IMAGE_MODEL
  end
end
