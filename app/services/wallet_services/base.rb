module WalletServices
  # Template for money operations: validate, lock the wallets, replay check,
  # balance check, then append one ledger record, all in one DB transaction.
  class Base
    # decimal(19,4): at most 15 integer digits and 4 decimal places.
    AMOUNT_FORMAT = /\A\d{1,15}(\.\d{1,4})?\z/

    def initialize(amount:, description: nil, reference: nil)
      @amount = parse_amount(amount)
      @description = description.presence
      @reference = reference.presence
    end

    # Returns the ledger record. For a replayed idempotency key this is the
    # original record, so +previously_new_record?+ is false.
    def call
      ApplicationRecord.transaction do
        lock_wallets
        replayed || create_record
      end
    end

    private

    attr_reader :amount, :description, :reference

    def parse_amount(value)
      text = value.is_a?(BigDecimal) ? value.to_s("F") : value.to_s
      parsed = BigDecimal(text) if text.match?(AMOUNT_FORMAT)
      return parsed if parsed&.positive?

      raise InvalidAmount, "Amount must be a positive number with at most 4 decimal places"
    end

    # Always lock in id order so opposite transfers cannot deadlock.
    def lock_wallets
      [ source_wallet, target_wallet ].compact.sort_by(&:id).each(&:lock!)
    end

    def replayed
      return unless reference

      existing = if source_wallet
        Transaction.find_by(source_wallet_id: source_wallet.id, reference: reference)
      else
        Transaction.find_by(source_wallet_id: nil, target_wallet_id: target_wallet.id, reference: reference)
      end
      return unless existing
      return existing if same_operation?(existing)

      raise IdempotencyConflict, "Idempotency key was already used for a different operation"
    end

    def same_operation?(record)
      record.instance_of?(record_class) && record.amount == amount &&
        record.target_wallet_id == target_wallet&.id
    end

    def create_record
      ensure_sufficient_balance if source_wallet
      record_class.create!(
        source_wallet: source_wallet, target_wallet: target_wallet,
        amount: amount, description: description, reference: reference
      )
    end

    def ensure_sufficient_balance
      raise InsufficientBalance, "Insufficient balance" if source_wallet.balance < amount
    end

    def source_wallet = nil
    def target_wallet = nil
  end
end
