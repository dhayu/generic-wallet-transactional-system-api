ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

module WalletTestHelpers
  PASSWORD = "password123"

  def create_user(balance: nil, email: "user-#{SecureRandom.hex(4)}@example.com")
    user = User.create!(name: "Test User", email: email, password: PASSWORD)
    WalletServices::Deposit.new(wallet: user.wallet, amount: balance).call if balance
    user
  end
end

class ActiveSupport::TestCase
  include WalletTestHelpers
end
