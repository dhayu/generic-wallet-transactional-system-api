module Api
  module V1
    class WalletsController < ApplicationController
      def show
        wallet = current_wallet
        render json: { wallet: {
          id: wallet.id, owner_type: wallet.owner_type, owner_id: wallet.owner_id,
          balance: wallet.balance.to_s("F")
        } }
      end
    end
  end
end
