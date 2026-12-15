require "bigdecimal"
require_relative "latest_stock_price/version"
require_relative "latest_stock_price/errors"
require_relative "latest_stock_price/client"
require_relative "latest_stock_price/fixture_transport"

# Standalone client for the Latest Stock Price RapidAPI. No Rails dependency.
module LatestStockPrice
  class << self
    attr_writer :client

    def client
      @client ||= Client.new(api_key: ENV["RAPIDAPI_KEY"])
    end

    def price(symbol) = client.price(symbol)
    def prices(symbol, period) = client.prices(symbol, period)
    def price_all = client.price_all
    def source = client.source
  end
end
