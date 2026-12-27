require "bcrypt"

class RegistrationService
  def self.call(attributes:, ip_address:)
    new(attributes: attributes, ip_address: ip_address).call
  end

  def initialize(attributes:, ip_address:)
    @attributes = attributes
    @ip_address = ip_address
  end

  def call
    email = normalize_email(@attributes[:email])
    role = @attributes[:account_type].to_s

    return Authentication::ServiceResult.failure(code: :invalid_role) unless %w[participant organization judge].include?(role)
    return Authentication::ServiceResult.failure(code: :invalid_input) unless valid_registration?
    return Authentication::ServiceResult.failure(code: :rate_limited) unless allowed_attempt?(email)
    return Authentication::ServiceResult.failure(code: :unavailable) if User.where(normalized_email: email).exists? || User.where(email: email).exists?

    pending_registration = PendingRegistration.where(normalized_email: email).first
    if pending_registration && pending_registration.expires_at > Time.current
      return Authentication::EmailVerificationService.resend(pending_registration: pending_registration, ip_address: @ip_address)
    end

    return Authentication::ServiceResult.failure(code: :delivery_unavailable) unless AuthenticationMailer.delivery_configured?

    PendingRegistration.where(normalized_email: email).delete_all
    pending_registration = PendingRegistration.create!(
      full_name: @attributes[:full_name].to_s.strip,
      email: email,
      normalized_email: email,
      password_digest: BCrypt::Password.create(@attributes[:password]).to_s,
      role: role,
      terms_accepted: true,
      expires_at: Time.current + Authentication::Configuration.value(:pending_registration_expiry_minutes).minutes
    )
    verification = Authentication::EmailVerificationService.issue(pending_registration: pending_registration)
    challenge = verification.fetch(:challenge)

    AuthenticationMailer.verification_code(email: email, code: verification.fetch(:code)).deliver_now
    Authentication::AuditService.record(
      event_type: "registration_verification_requested",
      ip_address: @ip_address
    )

    Authentication::ServiceResult.success(value: pending_registration, code: :verification_sent)
  rescue Mongo::Error::OperationFailure => error
    raise unless error.code == 11_000

    pending_registration = PendingRegistration.where(normalized_email: email).first
    return Authentication::ServiceResult.failure(code: :unavailable) unless pending_registration

    Authentication::EmailVerificationService.resend(pending_registration: pending_registration, ip_address: @ip_address)
  rescue Net::SMTPError, SocketError, Timeout::Error, IOError, SystemCallError => error
    challenge&.destroy
    pending_registration&.destroy
    Rails.logger.error("Registration email delivery failed (#{error.class})")
    Authentication::ServiceResult.failure(code: :delivery_failed)
  end

  private

  def valid_registration?
    full_name = @attributes[:full_name].to_s.strip
    email = normalize_email(@attributes[:email])
    password = @attributes[:password].to_s
    confirmation = @attributes[:password_confirmation].to_s
    terms_accepted = ActiveModel::Type::Boolean.new.cast(@attributes[:terms_accepted])

    full_name.present? &&
      full_name.length <= 120 &&
      email.match?(/\A[^@\s]+@[^@\s]+\.[^@\s]+\z/) &&
    Authentication::PasswordPolicy.valid?(password) &&
      password == confirmation &&
      terms_accepted
  end

  def allowed_attempt?(email)
    key = "registration:#{email}:#{@ip_address}"
    Authentication::RateLimiter.allow?(
      key: key,
      limit: Authentication::Configuration.value(:registration_rate_limit),
      window: 1.hour
    )
  end

  def normalize_email(email)
    email.to_s.strip.downcase
  end
end
