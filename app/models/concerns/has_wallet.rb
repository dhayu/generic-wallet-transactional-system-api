# Include in any model that should own a wallet. The wallet is created in the
# same database transaction as its owner.
module HasWallet
  extend ActiveSupport::Concern

  included do
    has_one :wallet, as: :owner, dependent: :restrict_with_error
    after_create :create_wallet!
  end
end
