require "test_helper"

# HTTP is replaced by a fake transport: no network access.
class LatestStockPriceTest < ActiveSupport::TestCase
  test "sends RapidAPI headers over HTTPS and parses decimals" do
    seen = nil
    client = build(->(uri, headers) { seen = [ uri, headers ]; [ 200, '[{"symbol":"TCS","lastPrice":1.1}]' ] })

    row = client.price("tcs")

    assert_equal BigDecimal("1.1"), row["lastPrice"]
    assert_equal "https://latest-stock-price.p.rapidapi.com/any", seen[0].to_s
    assert_equal "secret-key", seen[1]["X-RapidAPI-Key"]
  end

  test "prices encodes symbol and period" do
    seen = nil
    build(->(uri, _) { seen = uri; [ 200, "[]" ] }).prices("M&M", "1w")

    assert_equal "symbol=M%26M&period=1w", seen.query
  end

  test "raises library errors" do
    {
      ->(*) { [ 500, "" ] } => LatestStockPrice::HTTPError,
      ->(*) { [ 200, "<html>" ] } => LatestStockPrice::ParseError,
      ->(*) { [ 200, "{}" ] } => LatestStockPrice::ParseError,
      ->(*) { raise Net::ReadTimeout } => LatestStockPrice::TimeoutError,
      ->(*) { raise SocketError } => LatestStockPrice::NetworkError
    }.each do |transport, expected|
      error = assert_raises(expected) { build(transport).price_all }
      assert_not_includes error.message, "secret-key"
    end
  end

  test "requires an API key" do
    assert_raises(LatestStockPrice::ConfigurationError) { LatestStockPrice::Client.new(api_key: "").price_all }
  end

  private

  def build(transport)
    LatestStockPrice::Client.new(api_key: "secret-key", transport: transport)
  end
end
