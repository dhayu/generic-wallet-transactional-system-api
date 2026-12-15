module WalletServices
  class Error < StandardError; end
  class InvalidAmount < Error; end
  class SameWallet < Error; end
  class InsufficientBalance < Error; end
  class IdempotencyConflict < Error; end
end
