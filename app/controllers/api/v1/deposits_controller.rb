module Api
  module V1
    class DepositsController < ApplicationController
      include TransactionRendering

      def create
        return unless owns_wallet_param?(:target_wallet_id)

        render_transaction WalletServices::Deposit.new(wallet: current_wallet, **operation_options).call
      end
    end
  end
end
