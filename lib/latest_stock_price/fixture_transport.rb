require "json"

module LatestStockPrice
  # Offline SAMPLE data for local demos, because the original RapidAPI listing
  # is no longer available. These are not real market prices.
  class FixtureTransport
    ROWS = [
      { "symbol" => "RELIANCE", "lastPrice" => "2500.50" },
      { "symbol" => "TCS", "lastPrice" => "3900.00" },
      { "symbol" => "INFY", "lastPrice" => "1450.25" }
    ].freeze

    def call(uri, _headers)
      return [ 200, JSON.generate(ROWS) ] unless uri.path.end_with?("history")

      symbol = URI.decode_www_form(uri.query.to_s).to_h["symbol"].to_s.upcase
      row = ROWS.find { |item| item["symbol"] == symbol }
      return [ 404, "{}" ] unless row

      [ 200, JSON.generate([ row.merge("date" => "2026-01-01"), row.merge("date" => "2026-01-02") ]) ]
    end
  end
end
