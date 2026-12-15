class Wallet < ApplicationRecord
  OWNER_TYPES = %w[User Team Stock].freeze

  belongs_to :owner, polymorphic: true

  has_many :incoming_transactions, class_name: "Transaction",
    foreign_key: :target_wallet_id, inverse_of: :target_wallet, dependent: :restrict_with_error
  has_many :outgoing_transactions, class_name: "Transaction",
    foreign_key: :source_wallet_id, inverse_of: :source_wallet, dependent: :restrict_with_error

  validates :owner_id, uniqueness: { scope: :owner_type }

  # The ledger is the source of truth: there is no stored balance column.
  def balance
    incoming_transactions.sum(:amount) - outgoing_transactions.sum(:amount)
  end

  def transactions
    Transaction.where(source_wallet_id: id).or(Transaction.where(target_wallet_id: id))
  end
end
