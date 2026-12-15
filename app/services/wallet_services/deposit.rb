module WalletServices
  class Deposit < Base
    def initialize(wallet:, **options)
      super(**options)
      @wallet = wallet
    end

    private

    def target_wallet = @wallet
    def record_class = ::Deposit
  end
end
