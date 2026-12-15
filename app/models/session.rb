class Session < ApplicationRecord
  TTL = 24.hours

  belongs_to :user

  scope :active, -> { where("expires_at > ?", Time.current) }

  # Only the token digest is stored. The raw token is returned once.
  def self.start!(user)
    token = SecureRandom.urlsafe_base64(32)
    session = create!(user: user, token_digest: digest(token), expires_at: TTL.from_now)
    [ session, token ]
  end

  def self.find_active_by_token(token)
    return if token.blank?

    active.find_by(token_digest: digest(token))
  end

  def self.digest(token)
    OpenSSL::Digest::SHA256.hexdigest(token)
  end
end
