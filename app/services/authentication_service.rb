require "bcrypt"

class AuthenticationService
  DUMMY_PASSWORD_DIGEST = BCrypt::Password.create("nexora-login-dummy").to_s.freeze

  def self.authenticate(email:, password:, ip_address:)
    normalized_email = email.to_s.strip.downcase
    return invalid_credentials(password) if password.to_s.bytesize > 72

    rate_key = "login:#{normalized_email}:#{ip_address}"
    allowed = Authentication::RateLimiter.allow?(
      key: rate_key,
      limit: Authentication::Configuration.value(:login_rate_limit),
      window: Authentication::Configuration.value(:login_rate_window_minutes).minutes
    )
    return Authentication::ServiceResult.failure(code: :rate_limited) unless allowed

    user = User.where(normalized_email: normalized_email).first ||
      User.where(email: normalized_email).first
    return invalid_credentials(password) unless user
    return invalid_credentials(password) if user.locked_until && user.locked_until > Time.current
    return invalid_credentials(password) unless user.authenticated_status?
    unless user.authenticate(password.to_s)
      record_failed_login(user, ip_address)
      return invalid_credentials(password)
    end

    user.update!(
      failed_login_attempts: 0,
      locked_until: nil,
      account_locked_at: nil,
      last_login_at: Time.current,
      last_login_ip: ip_address
    )
    Authentication::AuditService.record(event_type: "login_succeeded", target: user, ip_address: ip_address)
    Authentication::ServiceResult.success(value: user)
  end

  def self.record_failed_login(user, ip_address)
    user.inc(failed_login_attempts: 1)
    user.reload
    return if user.failed_login_attempts < Authentication::Configuration.value(:login_lockout_attempts)

    locked_until = Time.current + Authentication::Configuration.value(:login_lockout_minutes).minutes
    user.update!(locked_until: locked_until, account_locked_at: Time.current)
    Authentication::AuditService.record(
      event_type: "account_locked",
      target: user,
      ip_address: ip_address,
      metadata: { failed_attempts: user.failed_login_attempts }
    )
  end
  private_class_method :record_failed_login

  def self.invalid_credentials(password)
    BCrypt::Password.new(DUMMY_PASSWORD_DIGEST).is_password?(password.to_s)
    Authentication::ServiceResult.failure(code: :invalid_credentials)
  end
  private_class_method :invalid_credentials
end
