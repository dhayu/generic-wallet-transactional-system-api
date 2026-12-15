module TransactionRendering
  private

  def transaction_json(record)
    {
      id: record.id,
      type: record.type,
      amount: record.amount.to_s("F"),
      source_wallet_id: record.source_wallet_id,
      target_wallet_id: record.target_wallet_id,
      reference: record.reference,
      description: record.description,
      created_at: record.created_at.iso8601
    }
  end

  # 201 for a new ledger record, 200 when an idempotency key replays one.
  def render_transaction(record)
    render json: { transaction: transaction_json(record), balance: current_wallet.balance.to_s("F") },
      status: record.previously_new_record? ? :created : :ok
  end

  def operation_options
    {
      amount: params.require(:amount),
      description: params[:description],
      reference: request.headers["Idempotency-Key"]
    }
  end

  # A client-supplied wallet id is only accepted when it is the user's own.
  def owns_wallet_param?(key)
    return true if params[key].blank? || params[key].to_s == current_wallet.id.to_s

    render_error :forbidden, "forbidden", "You cannot operate on that wallet"
    false
  end
end
