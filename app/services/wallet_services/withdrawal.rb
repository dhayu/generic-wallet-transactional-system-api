module WalletServices
  class Withdrawal < Base
    def initialize(wallet:, **options)
      super(**options)
      @wallet = wallet
    end

    private

    def source_wallet = @wallet
    def record_class = ::Withdrawal
  end
end
