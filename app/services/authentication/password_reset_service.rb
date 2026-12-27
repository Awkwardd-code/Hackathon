module Authentication
  class PasswordResetService
    def self.request(email:, ip_address:)
      normalized_email = email.to_s.strip.downcase
      allowed = RateLimiter.allow?(
        key: "password-reset:#{normalized_email}:#{ip_address}",
        limit: Configuration.value(:password_reset_rate_limit),
        window: 1.hour
      )
      return ServiceResult.success(code: :accepted) unless allowed
      return ServiceResult.failure(code: :delivery_unavailable) unless AuthenticationMailer.delivery_configured?

      user = User.where(normalized_email: normalized_email).first ||
        User.where(email: normalized_email).first
      return ServiceResult.success(code: :accepted) unless reset_eligible?(user)

      now = Time.current
      PasswordReset.where(user_id: user.id, consumed_at: nil).update_all(consumed_at: now)
      token = Cryptography.secure_token
      reset = PasswordReset.create!(
        user: user,
        token_digest: Cryptography.digest(token),
        expires_at: now + Configuration.value(:password_reset_expiry_minutes).minutes,
        requested_ip: ip_address
      )
      AuthenticationMailer.password_reset(email: user.email, token: token).deliver_now
      AuditService.record(event_type: "password_reset_requested", target: user, ip_address: ip_address)

      ServiceResult.success(code: :accepted)
    rescue Net::SMTPError, SocketError, Timeout::Error, IOError, SystemCallError => error
      reset&.destroy
      Rails.logger.error("Password reset email delivery failed (#{error.class})")
      ServiceResult.success(code: :accepted)
    end

    def self.valid_token?(token)
      return false if token.blank?

      PasswordReset.where(
        token_digest: Cryptography.digest(token),
        consumed_at: nil,
        :expires_at.gt => Time.current
      ).exists?
    end

    def self.reset(token:, password:, password_confirmation:, ip_address:)
      return ServiceResult.failure(code: :invalid_token) if token.blank?
      return ServiceResult.failure(code: :password_mismatch) unless password == password_confirmation
      return ServiceResult.failure(code: :weak_password) unless PasswordPolicy.valid?(password)

      now = Time.current
      digest = Cryptography.digest(token)
      reset = PasswordReset.where(
        token_digest: digest,
        consumed_at: nil,
        :expires_at.gt => now
      ).first
      return ServiceResult.failure(code: :invalid_token) unless reset

      user = reset.user
      return ServiceResult.failure(code: :invalid_account) unless reset_eligible?(user)

      user.password = password
      user.password_confirmation = password_confirmation
      user.password_changed_at = now
      user.session_version = user.session_version.to_i + 1
      return ServiceResult.failure(code: :weak_password) unless user.valid?

      consumed = PasswordReset.where(
        id: reset.id,
        token_digest: digest,
        consumed_at: nil,
        :expires_at.gt => now
      ).update_all(consumed_at: now)
      return ServiceResult.failure(code: :invalid_token) if consumed.zero?

      user.save!
      SessionService.revoke_all(user: user, ip_address: ip_address, increment_version: false)
      PasswordReset.where(user_id: user.id, consumed_at: nil).update_all(consumed_at: now)
      AuditService.record(event_type: "password_reset_completed", target: user, ip_address: ip_address)
      notify_password_changed(user)

      ServiceResult.success(value: user, code: :password_changed)
    end

    def self.reset_eligible?(user)
      user && user.email_verified? && %w[active pending_approval].include?(user.account_status)
    end
    private_class_method :reset_eligible?

    def self.notify_password_changed(user)
      return unless AuthenticationMailer.delivery_configured?

      AuthenticationMailer.password_changed(email: user.email).deliver_now
    rescue Net::SMTPError, SocketError, Timeout::Error, IOError, SystemCallError => error
      Rails.logger.error("Password-change notification delivery failed (#{error.class})")
    end
    private_class_method :notify_password_changed
  end
end
