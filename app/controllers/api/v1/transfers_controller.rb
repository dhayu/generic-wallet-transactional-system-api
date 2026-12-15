module Api
  module V1
    class TransfersController < ApplicationController
      include TransactionRendering

      def create
        return unless owns_wallet_param?(:source_wallet_id)

        render_transaction WalletServices::Transfer.new(
          source_wallet: current_wallet, target_wallet: target_wallet, **operation_options
        ).call
      end

      private

      # Either target_wallet_id, or target_owner_type + target_owner_id.
      def target_wallet
        return Wallet.find(params[:target_wallet_id]) if params[:target_wallet_id].present?

        type = params.require(:target_owner_type)
        raise ActiveRecord::RecordNotFound unless Wallet::OWNER_TYPES.include?(type)

        Wallet.find_by!(owner_type: type, owner_id: params.require(:target_owner_id))
      end
    end
  end
end
