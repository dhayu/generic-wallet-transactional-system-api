module Api
  module V1
    class StocksController < ApplicationController
      rescue_from LatestStockPrice::Error do |error|
        status, code = case error
        when LatestStockPrice::NotFoundError then [ :not_found, "symbol_not_found" ]
        when LatestStockPrice::ConfigurationError then [ :service_unavailable, "stock_api_not_configured" ]
        else [ :bad_gateway, "stock_api_error" ]
        end
        render_error status, code, error.message
      end

      def index
        render json: { stocks: Stock.includes(:wallet).order(:symbol).map { |stock|
          { id: stock.id, symbol: stock.symbol, name: stock.name, wallet_id: stock.wallet&.id }
        } }
      end

      def price
        render_prices LatestStockPrice.price(params[:symbol])
      end

      def prices
        render_prices LatestStockPrice.prices(params[:symbol], params.require(:period))
      end

      def price_all
        render_prices LatestStockPrice.price_all
      end

      private

      def render_prices(data)
        render json: { source: LatestStockPrice.source, data: data }
      end
    end
  end
end
