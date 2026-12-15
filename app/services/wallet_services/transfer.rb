module WalletServices
  class Transfer < Base
    def initialize(source_wallet:, target_wallet:, **options)
      super(**options)
      raise SameWallet, "Cannot transfer to the same wallet" if source_wallet.id == target_wallet.id

      @source_wallet = source_wallet
      @target_wallet = target_wallet
    end

    private

    attr_reader :source_wallet, :target_wallet

    def record_class = ::Transfer
  end
end
