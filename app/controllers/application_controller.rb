class ApplicationController < ActionController::API
  before_action :authenticate!

  rescue_from ActiveRecord::RecordNotFound do
    render_error :not_found, "not_found", "Resource not found"
  end
  rescue_from ActiveRecord::RecordInvalid do |error|
    render_error :unprocessable_content, "validation_failed", error.record.errors.full_messages.to_sentence
  end
  rescue_from ActionController::ParameterMissing do |error|
    render_error :bad_request, "parameter_missing", "Missing parameter: #{error.param}"
  end
  rescue_from WalletServices::InvalidAmount do |error|
    render_error :unprocessable_content, "invalid_amount", error.message
  end
  rescue_from WalletServices::SameWallet do |error|
    render_error :unprocessable_content, "same_wallet", error.message
  end
  rescue_from WalletServices::InsufficientBalance do |error|
    render_error :unprocessable_content, "insufficient_balance", error.message
  end
  rescue_from WalletServices::IdempotencyConflict do |error|
    render_error :conflict, "idempotency_conflict", error.message
  end

  private

  attr_reader :current_session

  def authenticate!
    token = request.authorization.to_s[/\ABearer (.+)\z/, 1]
    @current_session = Session.find_active_by_token(token)
    render_error :unauthorized, "unauthorized", "A valid session token is required" unless @current_session
  end

  def current_user = current_session.user
  def current_wallet = current_user.wallet

  def render_error(status, code, message)
    render json: { error: { code: code, message: message } }, status: status
  end
end
