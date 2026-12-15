# Base class for the STI ledger. Records are append-only.
class Transaction < ApplicationRecord
  TYPES = %w[Deposit Withdrawal Transfer].freeze

  belongs_to :source_wallet, class_name: "Wallet", optional: true
  belongs_to :target_wallet, class_name: "Wallet", optional: true

  validates :type, inclusion: { in: TYPES }
  validates :amount, numericality: { greater_than: 0 }
  validates :reference, length: { maximum: 255 }
  validate :at_least_one_wallet
  validate :wallets_must_be_different

  def readonly?
    persisted?
  end

  private

  def at_least_one_wallet
    return if source_wallet || target_wallet

    errors.add(:base, "A source or target wallet is required")
  end

  def wallets_must_be_different
    return unless source_wallet && target_wallet && source_wallet == target_wallet

    errors.add(:base, "Source and target wallets must be different")
  end
end
