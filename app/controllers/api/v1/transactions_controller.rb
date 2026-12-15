module Api
  module V1
    class TransactionsController < ApplicationController
      include TransactionRendering

      MAX_PER_PAGE = 100

      def index
        page = params[:page].to_i.clamp(1, 1_000_000)
        per_page = (params[:per_page].presence || 20).to_i.clamp(1, MAX_PER_PAGE)
        scope = current_wallet.transactions
        records = scope.order(id: :desc).limit(per_page).offset((page - 1) * per_page)

        render json: {
          transactions: records.map { |record| transaction_json(record) },
          meta: { page: page, per_page: per_page, total: scope.count }
        }
      end
    end
  end
end
