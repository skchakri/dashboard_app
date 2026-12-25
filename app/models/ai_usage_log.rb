class AiUsageLog < ApplicationRecord
  belongs_to :user
  belongs_to :company

  validates :model_type, presence: true, inclusion: { in: %w[text image] }
  validates :ai_model, presence: true
  validates :cost_cents, presence: true, numericality: { greater_than_or_equal_to: 0 }
  validates :input_tokens, numericality: { greater_than_or_equal_to: 0 }
  validates :output_tokens, numericality: { greater_than_or_equal_to: 0 }

  scope :for_company, ->(company) { where(company: company) }
  scope :for_user, ->(user) { where(user: user) }
  scope :text_generation, -> { where(model_type: "text") }
  scope :image_generation, -> { where(model_type: "image") }
  scope :recent, -> { order(created_at: :desc) }
  scope :by_date_range, ->(start_date, end_date) { where(created_at: start_date..end_date) }

  # Cost calculation helpers
  def cost_dollars
    cost_cents / 100.0
  end

  def self.total_cost_for_company(company)
    for_company(company).sum(:cost_cents) / 100.0
  end

  def self.total_cost_for_user(user)
    for_user(user).sum(:cost_cents) / 100.0
  end

  # One row per user with their totals, busiest first. Chain it onto any scope.
  def self.usage_by_user
    joins(:user)
      .select("users.email, users.id as user_id,
              COUNT(*) as request_count,
              SUM(input_tokens + output_tokens) as total_tokens")
      .group("users.id, users.email")
      .order("request_count DESC, users.email")
  end

  # A plan has no price per request, so cost_cents stays 0. Only requests from before Claude have a cost.
  def self.log_usage(user:, company:, model_type:, ai_model:, prompt:, response:,
                     input_tokens: 0, output_tokens: 0, request_type:, platform: nil, metadata: {})
    create!(
      user: user,
      company: company,
      model_type: model_type,
      ai_model: ai_model,
      prompt_text: prompt&.truncate(10000), # Limit stored prompt size
      response_text: response&.truncate(10000), # Limit stored response size
      input_tokens: input_tokens,
      output_tokens: output_tokens,
      request_type: request_type,
      platform: platform,
      metadata: metadata
    )
  rescue StandardError => e
    Rails.logger.error "Failed to log AI usage: #{e.message}"
    nil
  end
end
