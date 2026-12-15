# PBKDF2-HMAC-SHA256 password hashing using only Ruby's OpenSSL.
module PasswordHasher
  ITERATIONS = Rails.env.test? ? 1_000 : 600_000
  KEY_LENGTH = 32

  module_function

  def generate_salt
    SecureRandom.hex(16)
  end

  def digest(password, salt)
    OpenSSL::PKCS5.pbkdf2_hmac(password, salt, ITERATIONS, KEY_LENGTH, "SHA256").unpack1("H*")
  end

  def matches?(password, salt:, digest:)
    ActiveSupport::SecurityUtils.secure_compare(self.digest(password, salt), digest)
  end
end
