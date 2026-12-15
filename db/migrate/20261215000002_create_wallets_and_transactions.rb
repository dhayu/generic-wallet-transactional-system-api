class CreateWalletsAndTransactions < ActiveRecord::Migration[8.1]
  def change
    create_table :wallets do |t|
      t.references :owner, polymorphic: true, null: false, index: { unique: true }
      t.timestamps
    end

    create_table :transactions do |t|
      t.string :type, null: false
      t.references :source_wallet, foreign_key: { to_table: :wallets }
      t.references :target_wallet, foreign_key: { to_table: :wallets }
      t.decimal :amount, precision: 19, scale: 4, null: false
      t.string :reference
      t.text :description
      t.timestamps
    end

    add_check_constraint :transactions, "amount > 0", name: "transactions_amount_positive"
    add_check_constraint :transactions, <<~SQL.squish, name: "transactions_wallets_match_type"
      (type = 'Deposit' AND source_wallet_id IS NULL AND target_wallet_id IS NOT NULL) OR
      (type = 'Withdrawal' AND source_wallet_id IS NOT NULL AND target_wallet_id IS NULL) OR
      (type = 'Transfer' AND source_wallet_id IS NOT NULL AND target_wallet_id IS NOT NULL
        AND source_wallet_id <> target_wallet_id)
    SQL

    # An idempotency key is unique per initiating wallet: the source wallet for
    # withdrawals and transfers, the target wallet for deposits.
    add_index :transactions, [ :source_wallet_id, :reference ], unique: true,
      where: "reference IS NOT NULL AND source_wallet_id IS NOT NULL",
      name: "index_transactions_on_source_and_reference"
    add_index :transactions, [ :target_wallet_id, :reference ], unique: true,
      where: "reference IS NOT NULL AND source_wallet_id IS NULL",
      name: "index_transactions_on_deposit_target_and_reference"
  end
end
