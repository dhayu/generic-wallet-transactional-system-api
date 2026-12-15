# Generic Wallet Transactional System API

**Ruby on Rails Developer — Technical Assessment**  
**Candidate:** Eko Dayu Prasetyo

A JSON API for wallets owned by users, teams, stocks, or any other model, with deposits, withdrawals, and transfers recorded in an append-only ledger.

Design document: [`docs/Wallet_Assessment_Eko_Dayu_Prasetyo.pdf`](docs/Wallet_Assessment_Eko_Dayu_Prasetyo.pdf)

## Stack

- Ruby 3.4.13, Rails 8.1 (API mode)
- PostgreSQL (tested with 16)
- No authentication gem and no HTTP client gem

## Run it

PostgreSQL must be running locally. To use another server, set `DATABASE_URL`.

```sh
bundle install
bin/rails db:prepare db:seed
LATEST_STOCK_PRICE_MODE=fixture bin/rails server
```

In a second terminal, run the end-to-end check:

```sh
bin/smoke http://localhost:3000
```

Seeded users are `alice@example.com` and `bob@example.com`, password `password123`. These are demo credentials; the seed task refuses to run in production. Login is limited to 10 attempts per 3 minutes, so repeated smoke runs can receive `429`.

## Test

```sh
bin/rails test    # business rules, concurrency, auth, API, stock library
bin/rubocop
bin/brakeman
```

Tests never call the network.

## API

All endpoints except login require `Authorization: Bearer <token>`.

| Method | Path | Body or query |
|---|---|---|
| POST | `/api/v1/login` | `email`, `password` |
| DELETE | `/api/v1/logout` | |
| GET | `/api/v1/wallet` | |
| GET | `/api/v1/wallet/transactions` | `page`, `per_page` (max 100) |
| POST | `/api/v1/deposits` | `amount`, `description` |
| POST | `/api/v1/withdrawals` | `amount`, `description` |
| POST | `/api/v1/transfers` | `amount`, `description`, and `target_wallet_id` or `target_owner_type` + `target_owner_id` |
| GET | `/api/v1/stocks` | |
| GET | `/api/v1/stocks/:symbol/price` | |
| GET | `/api/v1/stocks/:symbol/prices` | `period` |
| GET | `/api/v1/stocks/prices/all` | |

```sh
TOKEN=$(curl -s localhost:3000/api/v1/login -H 'Content-Type: application/json' \
  -d '{"email":"alice@example.com","password":"password123"}' | ruby -rjson -e 'puts JSON.parse($stdin.read)["token"]')

curl -s localhost:3000/api/v1/deposits -H "Authorization: Bearer $TOKEN" \
  -H 'Content-Type: application/json' -H 'Idempotency-Key: order-123' -d '{"amount":"100.50"}'
```

Send amounts as strings to keep decimal precision. Errors have the shape `{"error":{"code":"insufficient_balance","message":"Insufficient balance"}}`.

## How it works

| Concern | Implementation |
|---|---|
| Generic ownership | Polymorphic `Wallet#owner`; include `HasWallet` to give a model a wallet |
| Transaction types | STI: `Deposit`, `Withdrawal`, `Transfer` |
| Balance | Incoming minus outgoing ledger amounts; no stored balance |
| Money operations | `WalletServices`, one database transaction per operation |
| Concurrency | `SELECT … FOR UPDATE` on wallets, locked in id order to avoid deadlocks |
| Integrity | Check constraints, foreign keys, unique indexes, read-only ledger records |
| Retries | `Idempotency-Key` header, unique per initiating wallet; a reused key with a different operation returns `409` |
| Authentication | PBKDF2-HMAC-SHA256 passwords; random session tokens stored only as digests, valid for 24 hours |
| Authorization | Money always leaves the signed-in user's own wallet |

## Stock price API

The library lives in `lib/latest_stock_price` and has no Rails dependency:

```ruby
LatestStockPrice.price("TCS")
LatestStockPrice.prices("TCS", "1w")
LatestStockPrice.price_all
```

**The original RapidAPI listing could not be used.** As of December 2026, `GET https://latest-stock-price.p.rapidapi.com/any` answers `404 "API doesn't exists"`, so the client has not been verified against a live service.

- `price` and `price_all` use `/any` and expect a JSON array of objects with a `symbol` field, based on third-party descriptions of the former API.
- `prices` uses `/history?symbol=&period=`. **This path and its parameters are an assumption**; I found no documentation for them.
- `LATEST_STOCK_PRICE_MODE=fixture` serves built-in **sample data, not market prices**. Responses are marked `"source": "fixture (sample data)"`.

For a live provider, set `RAPIDAPI_KEY`, and if needed `RAPIDAPI_HOST`, `LATEST_STOCK_PRICE_ALL_PATH`, and `LATEST_STOCK_PRICE_HISTORY_PATH`. A provider with a different response format also needs changes in the client.

## Limitations

- Single currency.
- Any signed-in user can deposit into their own wallet; there is no payment provider behind it.
- Team and stock wallets can receive transfers, but no one can spend from them because there is no membership model.
- Balances are summed on each request. A large ledger would need snapshots or a cached balance.
- The login rate limit uses the Rails cache store; multiple servers need a shared one.

## Author

**Eko Dayu Prasetyo** — [@dhayu](https://github.com/dhayu)
