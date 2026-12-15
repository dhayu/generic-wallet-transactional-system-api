require "test_helper"

class WalletServicesTest < ActiveSupport::TestCase
  setup do
    @source = create_user(balance: "100").wallet
    @target = create_user.wallet
  end

  test "deposit increases the balance and keeps decimal precision" do
    WalletServices::Deposit.new(wallet: @target, amount: "0.1").call
    WalletServices::Deposit.new(wallet: @target, amount: "0.2").call

    assert_equal BigDecimal("0.3"), @target.balance
  end

  test "rejects amounts that are not positive decimals" do
    [ "0", "-5", "abc", "", nil, "NaN", "Infinity", "1e5", "1.00001", "1" * 16 ].each do |amount|
      assert_raises(WalletServices::InvalidAmount, amount.inspect) do
        WalletServices::Deposit.new(wallet: @target, amount: amount)
      end
    end
  end

  test "withdrawal decreases the balance and can empty the wallet" do
    WalletServices::Withdrawal.new(wallet: @source, amount: "100").call

    assert_equal 0, @source.balance
  end

  test "withdrawal with insufficient balance is rejected" do
    assert_no_difference "Transaction.count" do
      assert_raises(WalletServices::InsufficientBalance) do
        WalletServices::Withdrawal.new(wallet: @source, amount: "100.0001").call
      end
    end
  end

  test "transfer moves money with a single ledger record" do
    assert_difference "Transaction.count", 1 do
      WalletServices::Transfer.new(source_wallet: @source, target_wallet: @target, amount: "40").call
    end
    assert_equal [ 60, 40 ], [ @source.balance, @target.balance ]
  end

  test "transfer to the same wallet is rejected" do
    assert_raises(WalletServices::SameWallet) do
      WalletServices::Transfer.new(source_wallet: @source, target_wallet: @source, amount: "1")
    end
  end

  test "transfer with insufficient balance creates nothing" do
    assert_no_difference "Transaction.count" do
      assert_raises(WalletServices::InsufficientBalance) do
        WalletServices::Transfer.new(source_wallet: @source, target_wallet: @target, amount: "101").call
      end
    end
  end

  test "a failure during a transfer rolls the database transaction back" do
    Transfer.define_method(:fail_after_insert) { raise "boom" }
    Transfer.after_create :fail_after_insert

    assert_no_difference "Transaction.count" do
      assert_raises(RuntimeError) do
        WalletServices::Transfer.new(source_wallet: @source, target_wallet: @target, amount: "10").call
      end
    end
    assert_equal 100, @source.balance
  ensure
    Transfer.skip_callback(:create, :after, :fail_after_insert)
    Transfer.remove_method(:fail_after_insert)
  end

  test "an idempotency key replays the original and rejects a different payload" do
    first = WalletServices::Withdrawal.new(wallet: @source, amount: "10", reference: "k1").call
    again = WalletServices::Withdrawal.new(wallet: @source, amount: "10", reference: "k1").call

    assert_equal first, again
    assert_not again.previously_new_record?
    assert_equal 90, @source.balance
    assert_raises(WalletServices::IdempotencyConflict) do
      WalletServices::Withdrawal.new(wallet: @source, amount: "11", reference: "k1").call
    end
  end

  test "different wallets can use the same idempotency key" do
    WalletServices::Deposit.new(wallet: @source, amount: "1", reference: "same").call
    WalletServices::Deposit.new(wallet: @target, amount: "1", reference: "same").call

    assert_equal [ 101, 1 ], [ @source.balance, @target.balance ]
  end
end
