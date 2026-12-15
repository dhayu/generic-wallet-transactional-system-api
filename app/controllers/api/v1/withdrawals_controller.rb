module Api
  module V1
    class WithdrawalsController < ApplicationController
      include TransactionRendering

      def create
        return unless owns_wallet_param?(:source_wallet_id)

        render_transaction WalletServices::Withdrawal.new(wallet: current_wallet, **operation_options).call
      end
    end
  end
end
