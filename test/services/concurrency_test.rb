require "test_helper"

# Uses real, separate database connections, so transactional tests are off.
class ConcurrencyTest < ActiveSupport::TestCase
  self.use_transactional_tests = false

  teardown do
    [ Transaction, Session, Wallet, User ].each(&:delete_all)
  end

  test "simultaneous withdrawals cannot overspend" do
    wallet_id = create_user(balance: "100").wallet.id

    results = run_concurrently(4) do
      WalletServices::Withdrawal.new(wallet: Wallet.find(wallet_id), amount: "60").call
      :ok
    rescue WalletServices::InsufficientBalance
      :rejected
    end

    assert_equal({ ok: 1, rejected: 3 }, results.tally)
    assert_equal 40, Wallet.find(wallet_id).balance
  end

  test "opposite transfers do not deadlock" do
    ids = [ create_user(balance: "100").wallet.id, create_user(balance: "100").wallet.id ]

    run_concurrently(4) do |index|
      source, target = index.even? ? ids : ids.reverse
      5.times do
        WalletServices::Transfer.new(source_wallet: Wallet.find(source), target_wallet: Wallet.find(target), amount: "1").call
      end
    end

    assert_equal 200, ids.sum { |id| Wallet.find(id).balance }
  end

  test "concurrent retries with one idempotency key create one record" do
    wallet_id = create_user.wallet.id

    run_concurrently(4) do
      WalletServices::Deposit.new(wallet: Wallet.find(wallet_id), amount: "5", reference: "retry").call
    end

    assert_equal 5, Wallet.find(wallet_id).balance
  end

  private

  def run_concurrently(count)
    start = Queue.new
    threads = Array.new(count) do |index|
      Thread.new do
        start.pop
        ActiveRecord::Base.connection_pool.with_connection { yield index }
      end
    end
    count.times { start << true }
    threads.map(&:value)
  end
end
