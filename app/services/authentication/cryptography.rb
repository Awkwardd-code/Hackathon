require "openssl"
require "securerandom"

module Authentication
  module Cryptography
    def self.digest(value)
      OpenSSL::HMAC.hexdigest("SHA256", Rails.application.secret_key_base, value.to_s)
    end

    def self.secure_token
      SecureRandom.urlsafe_base64(32)
    end

    def self.verification_code
      SecureRandom.alphanumeric(Configuration.value(:verification_code_length)).upcase
    end

    def self.secure_compare(first, second)
      return false if first.blank? || second.blank? || first.bytesize != second.bytesize

      ActiveSupport::SecurityUtils.secure_compare(first, second)
    end
  end
end
