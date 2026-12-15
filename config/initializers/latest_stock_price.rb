require "latest_stock_price"

Rails.application.config.to_prepare do
  fixture = ENV["LATEST_STOCK_PRICE_MODE"] == "fixture"

  LatestStockPrice.client = LatestStockPrice::Client.new(
    api_key: fixture ? "fixture" : ENV["RAPIDAPI_KEY"],
    host: ENV.fetch("RAPIDAPI_HOST", LatestStockPrice::Client::DEFAULT_HOST),
    paths: { all: ENV["LATEST_STOCK_PRICE_ALL_PATH"], history: ENV["LATEST_STOCK_PRICE_HISTORY_PATH"] },
    transport: (LatestStockPrice::FixtureTransport.new if fixture),
    source: fixture ? "fixture (sample data)" : "rapidapi"
  )
end
