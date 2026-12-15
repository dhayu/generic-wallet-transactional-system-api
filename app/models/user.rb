class User < ApplicationRecord
  include HasWallet

  has_many :sessions, dependent: :delete_all

  attr_reader :password

  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :name, presence: true
  validates :email, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :password, presence: true, on: :create
  validates :password, length: { minimum: 8 }, allow_nil: true

  def password=(value)
    @password = value
    return if value.blank?

    self.password_salt = PasswordHasher.generate_salt
    self.password_digest = PasswordHasher.digest(value, password_salt)
  end

  def authenticate(candidate)
    PasswordHasher.matches?(candidate.to_s, salt: password_salt, digest: password_digest)
  end

  # Returns the user for valid credentials, otherwise nil. A hash is computed for
  # unknown emails too, so response time does not reveal which emails exist.
  def self.sign_in(email:, password:)
    user = find_by(email: email.to_s)
    return user if user&.authenticate(password)

    PasswordHasher.digest(password.to_s, PasswordHasher.generate_salt) unless user
    nil
  end
end
