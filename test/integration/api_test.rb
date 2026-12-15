require "test_helper"

class ApiTest < ActionDispatch::IntegrationTest
  setup do
    @user = create_user(balance: "100", email: "api@example.com")
    @other = create_user(email: "other@example.com")
  end

  test "valid credentials return a token and only its digest is stored" do
    token = login

    assert_not_includes Session.pluck(:token_digest), token
    get "/api/v1/wallet", headers: auth(token)
    assert_response :ok
    assert_equal "100.0", response.parsed_body.dig("wallet", "balance")
  end

  test "invalid credentials are unauthorized" do
    post "/api/v1/login", params: { email: @user.email, password: "wrong-password" }, as: :json
    assert_response :unauthorized

    post "/api/v1/login", params: { email: "nobody@example.com", password: PASSWORD }, as: :json
    assert_response :unauthorized
  end

  test "missing, expired and revoked tokens are rejected" do
    get "/api/v1/wallet"
    assert_response :unauthorized

    token = login
    travel(Session::TTL + 1.second) do
      get "/api/v1/wallet", headers: auth(token)
      assert_response :unauthorized
    end

    delete "/api/v1/logout", headers: auth(token)
    assert_response :no_content
    get "/api/v1/wallet", headers: auth(token)
    assert_response :unauthorized
  end

  test "deposit, withdrawal and transfer" do
    headers = auth(login)

    post "/api/v1/deposits", params: { amount: "50" }, headers: headers, as: :json
    assert_response :created
    post "/api/v1/withdrawals", params: { amount: "30" }, headers: headers, as: :json
    assert_response :created
    post "/api/v1/transfers", params: { amount: "20", target_owner_type: "User", target_owner_id: @other.id },
      headers: headers, as: :json
    assert_response :created

    assert_equal "100.0", response.parsed_body["balance"]
    assert_equal 20, @other.wallet.balance
  end

  test "idempotency key header prevents a duplicate deposit" do
    headers = auth(login).merge("Idempotency-Key" => "abc")

    2.times { post "/api/v1/deposits", params: { amount: "5" }, headers: headers, as: :json }

    assert_response :ok
    assert_equal 105, @user.wallet.balance
  end

  test "errors are structured" do
    headers = auth(login)

    post "/api/v1/withdrawals", params: { amount: "500" }, headers: headers, as: :json
    assert_response :unprocessable_content
    assert_equal "insufficient_balance", response.parsed_body.dig("error", "code")

    post "/api/v1/deposits", params: {}, headers: headers, as: :json
    assert_response :bad_request

    post "/api/v1/transfers", params: { amount: "1", target_wallet_id: 0 }, headers: headers, as: :json
    assert_response :not_found
  end

  test "another user's wallet cannot be used as the source" do
    headers = auth(login)

    post "/api/v1/transfers", headers: headers, as: :json,
      params: { amount: "1", source_wallet_id: @other.wallet.id, target_wallet_id: @user.wallet.id }
    assert_response :forbidden

    post "/api/v1/deposits", headers: headers, as: :json, params: { amount: "1", target_wallet_id: @other.wallet.id }
    assert_response :forbidden
  end

  test "history is paginated and limited to the current wallet" do
    create_user(balance: "7")
    WalletServices::Deposit.new(wallet: @user.wallet, amount: "1").call

    get "/api/v1/wallet/transactions?per_page=1&page=2", headers: auth(login)

    assert_response :ok
    assert_equal 2, response.parsed_body.dig("meta", "total")
    assert_equal [ "100.0" ], response.parsed_body["transactions"].pluck("amount")
  end

  test "stock endpoints" do
    Stock.create!(symbol: "TCS", name: "Tata")
    original = LatestStockPrice.client
    LatestStockPrice.client = LatestStockPrice::Client.new(api_key: "test", transport: LatestStockPrice::FixtureTransport.new)
    headers = auth(login)

    get "/api/v1/stocks", headers: headers
    assert_equal [ "TCS" ], response.parsed_body["stocks"].pluck("symbol")
    get "/api/v1/stocks/prices/all", headers: headers
    assert_response :ok
    get "/api/v1/stocks/tcs/price", headers: headers
    assert_equal "TCS", response.parsed_body.dig("data", "symbol")
    get "/api/v1/stocks/TCS/prices?period=1w", headers: headers
    assert_response :ok
    get "/api/v1/stocks/NOPE/price", headers: headers
    assert_response :not_found

    LatestStockPrice.client = LatestStockPrice::Client.new(api_key: nil)
    get "/api/v1/stocks/prices/all", headers: headers
    assert_response :service_unavailable
  ensure
    LatestStockPrice.client = original
  end

  private

  def login
    post "/api/v1/login", params: { email: @user.email, password: PASSWORD }, as: :json
    assert_response :created
    response.parsed_body["token"]
  end

  def auth(token)
    { "Authorization" => "Bearer #{token}" }
  end
end
