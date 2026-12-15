Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  namespace :api do
    namespace :v1 do
      post "login", to: "sessions#create"
      delete "logout", to: "sessions#destroy"

      get "wallet", to: "wallets#show"
      get "wallet/transactions", to: "transactions#index"

      post "deposits", to: "deposits#create"
      post "withdrawals", to: "withdrawals#create"
      post "transfers", to: "transfers#create"

      get "stocks", to: "stocks#index"
      get "stocks/prices/all", to: "stocks#price_all"
      # Symbols may contain dots, e.g. RELIANCE.NS
      scope "stocks/:symbol", constraints: { symbol: %r{[^/]+} }, format: false do
        get "price", to: "stocks#price"
        get "prices", to: "stocks#prices"
      end
    end
  end
end
