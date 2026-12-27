module Authentication
  module PasswordPolicy
    def self.valid?(password)
      value = password.to_s
      value.length >= 8 &&
        value.bytesize <= 72 &&
        value.match?(/[a-z]/) &&
        value.match?(/[A-Z]/) &&
        value.match?(/\d/) &&
          value.match?(/[^A-Za-z0-9\s]/)
    end
  end
end
