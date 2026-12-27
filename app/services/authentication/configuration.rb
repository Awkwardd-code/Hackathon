require "uri"

module Authentication
  module Configuration
    DEFAULTS = {
      session_duration_days: 7,
      remember_me_duration_days: 30,
      verification_code_length: 8,
      verification_code_expiry_minutes: 5,
      verification_max_attempts: 5,
      verification_resend_cooldown_seconds: 60,
      verification_max_resends: 5,
      pending_registration_expiry_minutes: 30,
      password_reset_expiry_minutes: 30,
      login_rate_limit: 10,
      login_rate_window_minutes: 15,
      login_lockout_attempts: 5,
      login_lockout_minutes: 15,
      password_reset_rate_limit: 3,
      registration_rate_limit: 5
    }.freeze

    ENVIRONMENT_KEYS = {
      session_duration_days: "SESSION_DURATION_DAYS",
      remember_me_duration_days: "REMEMBER_ME_DURATION_DAYS",
      verification_code_length: "VERIFICATION_CODE_LENGTH",
      verification_code_expiry_minutes: "VERIFICATION_CODE_EXPIRY_MINUTES",
      verification_max_attempts: "VERIFICATION_MAX_ATTEMPTS",
      verification_resend_cooldown_seconds: "VERIFICATION_RESEND_COOLDOWN_SECONDS",
      verification_max_resends: "VERIFICATION_MAX_RESENDS",
      pending_registration_expiry_minutes: "PENDING_REGISTRATION_EXPIRY_MINUTES",
      password_reset_expiry_minutes: "PASSWORD_RESET_EXPIRY_MINUTES",
      login_rate_limit: "LOGIN_RATE_LIMIT",
      login_rate_window_minutes: "LOGIN_RATE_WINDOW_MINUTES",
      login_lockout_attempts: "LOGIN_LOCKOUT_ATTEMPTS",
      login_lockout_minutes: "LOGIN_LOCKOUT_MINUTES",
      password_reset_rate_limit: "PASSWORD_RESET_RATE_LIMIT",
      registration_rate_limit: "REGISTRATION_RATE_LIMIT"
    }.freeze

    def self.value(name)
      key = ENVIRONMENT_KEYS.fetch(name)
      raw = ENV.fetch(key, DEFAULTS.fetch(name).to_s)
      number = Integer(raw, 10)
      raise ArgumentError, "#{key} is outside the supported range" unless supported_range(name).cover?(number)

      number
    rescue ArgumentError
      raise ArgumentError, "#{key} must be a valid integer within the supported range"
    end

    def self.base_url
      raw = ENV["APP_BASE_URL"]
      raw = "http://localhost:3000" if raw.blank? && !Rails.env.production?
      return if raw.blank?

      uri = URI.parse(raw)
      return unless %w[http https].include?(uri.scheme) && uri.host.present?
      return if uri.userinfo.present? || uri.query.present? || uri.fragment.present?
      return if Rails.env.production? && uri.scheme != "https"

      uri
    rescue URI::InvalidURIError
      nil
    end

    def self.smtp_configured?
      ENV["SMTP_ADDRESS"].present? &&
        ENV["SMTP_PORT"].present? &&
        ENV["MAILER_FROM_ADDRESS"].present?
    end

    def self.google_oauth_configured?
      ENV["GOOGLE_CLIENT_ID"].present? &&
        ENV["GOOGLE_CLIENT_SECRET"].present? &&
        ENV["GOOGLE_REDIRECT_URI"].present? &&
        valid_google_redirect_uri?
    end

    def self.validate_production!
      errors = []
      errors << "MONGODB_URI must point to a non-local MongoDB database" unless valid_mongodb_uri?(ENV["MONGODB_URI"]) &&
        !local_mongodb_uri?(ENV["MONGODB_URI"])
      errors << "APP_BASE_URL must be an absolute HTTPS URL" unless base_url&.scheme == "https"

      google_variables = %w[GOOGLE_CLIENT_ID GOOGLE_CLIENT_SECRET GOOGLE_REDIRECT_URI]
      if google_variables.any? { |key| ENV[key].present? } && !google_oauth_configured?
        errors << "Google OAuth requires valid GOOGLE_CLIENT_ID, GOOGLE_CLIENT_SECRET, and GOOGLE_REDIRECT_URI values"
      end

      smtp_variables = %w[SMTP_ADDRESS SMTP_PORT MAILER_FROM_ADDRESS SMTP_USERNAME SMTP_PASSWORD]
      if smtp_variables.any? { |key| ENV[key].present? } &&
          (!smtp_configured? || !valid_smtp_settings?)
        errors << "SMTP configuration is incomplete or invalid"
      end

      if ENV["CLOUDINARY_URL"].present? && !valid_cloudinary_url?(ENV["CLOUDINARY_URL"])
        errors << "CLOUDINARY_URL must be a valid Cloudinary URL"
      end

      raise ArgumentError, "Invalid production configuration: #{errors.join('; ')}" if errors.any?

      true
    end

    def self.validate_test_database_isolated!
      test_uri = ENV["MONGODB_TEST_URI"]
      development_uri = ENV["MONGODB_URI"]
      return true if test_uri.blank?

      database = mongodb_database(test_uri).to_s
      unless database.match?(/\A(?:[^?]+[_-])?test\z/i)
        raise ArgumentError, "MONGODB_TEST_URI must use a database name ending in test"
      end
      return true if development_uri.blank?
      return true unless normalized_mongodb_uri(test_uri) == normalized_mongodb_uri(development_uri)

      raise ArgumentError, "MONGODB_TEST_URI must not point to the development database"
    end

    def self.smtp_settings
      {
        address: ENV.fetch("SMTP_ADDRESS"),
        port: Integer(ENV.fetch("SMTP_PORT", "587"), 10),
        user_name: ENV["SMTP_USERNAME"].presence,
        password: ENV["SMTP_PASSWORD"].presence,
        domain: ENV["SMTP_DOMAIN"].presence,
        authentication: ENV.fetch("SMTP_AUTHENTICATION", "plain").to_sym,
        enable_starttls_auto: true
      }.compact
    end

    def self.default_url_options
      uri = base_url
      return { host: "localhost", port: 3000, protocol: "http" } unless uri

      options = { host: uri.host, protocol: uri.scheme }
      options[:port] = uri.port unless [ 80, 443 ].include?(uri.port)
      options
    end

    def self.valid_google_redirect_uri?
      uri = URI.parse(ENV.fetch("GOOGLE_REDIRECT_URI"))
      return false unless uri.is_a?(URI::HTTP) && uri.host.present?
      return false unless uri.path == "/auth/google_oauth2/callback"
      return false if uri.userinfo.present? || uri.query.present? || uri.fragment.present?
      return false if Rails.env.production? && uri.scheme != "https"

      application_uri = base_url
      return true unless application_uri

      uri.scheme == application_uri.scheme &&
        uri.host == application_uri.host &&
        uri.port == application_uri.port
    rescue URI::InvalidURIError
      false
    end

    def self.valid_smtp_settings?
      port = Integer(ENV.fetch("SMTP_PORT"), 10)
      port.between?(1, 65_535) &&
        ENV["SMTP_ADDRESS"].present? &&
        ENV["MAILER_FROM_ADDRESS"].match?(/\A[^@\s]+@[^@\s]+\.[^@\s]+\z/) &&
        %w[plain login cram_md5].include?(ENV.fetch("SMTP_AUTHENTICATION", "plain"))
    rescue ArgumentError, TypeError
      false
    end
    private_class_method :valid_smtp_settings?

    def self.valid_mongodb_uri?(value)
      value.to_s.match?(/\Amongodb(?:\+srv)?:\/\/(?:[^@\/?#]+@)?[^\/?#]+\/[^\/?#]+(?:\?[^#]*)?\z/i)
    end
    private_class_method :valid_mongodb_uri?

    def self.local_mongodb_uri?(value)
      match = value.to_s.match(/\Amongodb(?:\+srv)?:\/\/(?:[^@\/?#]+@)?([^\/?#]+)\//i)
      return true unless match

      match[1].split(",").any? do |host|
        host.match?(/\A(?:localhost|127(?:\.\d{1,3}){3}|\[?::1\]?)(?::\d+)?\z/i)
      end
    end
    private_class_method :local_mongodb_uri?

    def self.valid_cloudinary_url?(value)
      uri = URI.parse(value)
      credentials = uri.userinfo.to_s.split(":", 2)
      uri.scheme == "cloudinary" && uri.host.present? && credentials.length == 2 &&
        credentials.all?(&:present?)
    rescue URI::InvalidURIError
      false
    end
    private_class_method :valid_cloudinary_url?

    def self.normalized_mongodb_uri(value)
      match = value.to_s.match(/\A(mongodb(?:\+srv)?:\/\/)(?:[^@\/?#]+@)?([^\/?#]+)\/([^?#]+)(?:\?([^#]*))?/i)
      return value.to_s.strip if match.nil?

      hosts = match[2].split(",").map(&:downcase).sort.join(",")
      "#{match[1].downcase}#{hosts}/#{match[3]}"
    end
    private_class_method :normalized_mongodb_uri

    def self.mongodb_database(value)
      value.to_s.match(/\Amongodb(?:\+srv)?:\/\/(?:[^@\/?#]+@)?[^\/?#]+\/([^?#]+)/i)&.[](1)
    end
    private_class_method :mongodb_database

    def self.supported_range(name)
      {
        session_duration_days: 1..30,
        remember_me_duration_days: 1..90,
        verification_code_length: 8..12,
        verification_code_expiry_minutes: 1..60,
        verification_max_attempts: 1..10,
        verification_resend_cooldown_seconds: 30..3600,
        verification_max_resends: 1..10,
        pending_registration_expiry_minutes: 5..120,
        password_reset_expiry_minutes: 5..60,
        login_rate_limit: 3..50,
        login_rate_window_minutes: 1..120,
        login_lockout_attempts: 3..20,
        login_lockout_minutes: 1..120,
        password_reset_rate_limit: 1..20,
        registration_rate_limit: 1..30
      }.fetch(name)
    end
    private_class_method :supported_range
  end
end
