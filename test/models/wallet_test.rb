require "test_helper"

class WalletTest < ActiveSupport::TestCase
  test "users, teams and stocks each get exactly one wallet" do
    owners = [ create_user, Team.create!(name: "Ops"), Stock.create!(symbol: "abc", name: "ABC") ]

    owners.each do |owner|
      assert_equal owner, owner.wallet.owner
      assert_not Wallet.new(owner: owner).valid?
      assert_raises(ActiveRecord::RecordNotUnique) do
        ApplicationRecord.transaction(requires_new: true) { Wallet.new(owner: owner).save!(validate: false) }
      end
    end
  end

  test "ledger records cannot be changed" do
    record = create_user(balance: "10").wallet.incoming_transactions.first

    assert_raises(ActiveRecord::ReadOnlyRecord) { record.update!(amount: 99) }
    assert_raises(ActiveRecord::ReadOnlyRecord) { record.destroy! }
  end

  test "model validations enforce the wallets required by each type" do
    wallet = create_user.wallet
    other = create_user.wallet

    assert_not Deposit.new(amount: 1).valid?
    assert_not Deposit.new(amount: 1, source_wallet: wallet, target_wallet: other).valid?
    assert_not Withdrawal.new(amount: 1, source_wallet: wallet, target_wallet: other).valid?
    assert_not Transfer.new(amount: 1, source_wallet: wallet, target_wallet: wallet).valid?
    assert_not Transaction.new(amount: 1, target_wallet: wallet).valid?
    assert_not Deposit.new(amount: 0, target_wallet: wallet).valid?
  end

  test "database constraints reject invalid rows that skip validations" do
    wallet = create_user.wallet

    [ Deposit.new(amount: -1, target_wallet: wallet),
      Deposit.new(amount: 1, source_wallet: wallet),
      Transfer.new(amount: 1, source_wallet: wallet, target_wallet: wallet) ].each do |record|
      assert_raises(ActiveRecord::StatementInvalid) do
        ApplicationRecord.transaction(requires_new: true) { record.save!(validate: false) }
      end
    end
  end
end
