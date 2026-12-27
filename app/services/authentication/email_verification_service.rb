module Authentication
  class EmailVerificationService
    def self.issue(pending_registration:)
      code = Cryptography.verification_code
      now = Time.current
      challenge = EmailVerification.create!(
        pending_registration: pending_registration,
        normalized_email: pending_registration.normalized_email,
        code_digest: Cryptography.digest(code),
        expires_at: now + Configuration.value(:verification_code_expiry_minutes).minutes,
        resend_after: now + Configuration.value(:verification_resend_cooldown_seconds).seconds
      )
      { challenge: challenge, code: code }
    end

    def self.resend(pending_registration:, ip_address:)
      return ServiceResult.failure(code: :expired) if pending_registration.expires_at <= Time.current
      allowed = RateLimiter.allow?(
        key: "verification-resend:#{pending_registration.id}:#{ip_address}",
        limit: Configuration.value(:verification_max_resends),
        window: 1.hour
      )
      return ServiceResult.failure(code: :rate_limited) unless allowed

      challenge = EmailVerification.where(
        pending_registration_id: pending_registration.id,
        consumed_at: nil
      ).order_by(created_at: :desc).first
      return ServiceResult.failure(code: :expired) unless challenge
      return ServiceResult.failure(code: :cooldown) if challenge.resend_after && challenge.resend_after > Time.current
      return ServiceResult.failure(code: :resend_limit) if challenge.resend_count >= Configuration.value(:verification_max_resends)
      return ServiceResult.failure(code: :delivery_unavailable) unless AuthenticationMailer.delivery_configured?

      code = Cryptography.verification_code
      now = Time.current
      updated = EmailVerification.collection.find_one_and_update(
        {
          "_id" => challenge.id,
          "consumed_at" => nil,
          "resend_count" => { "$lt" => Configuration.value(:verification_max_resends) },
          "resend_after" => { "$lte" => now }
        },
        {
          "$set" => {
            "code_digest" => Cryptography.digest(code),
            "expires_at" => now + Configuration.value(:verification_code_expiry_minutes).minutes,
            "attempts" => 0,
            "resend_after" => now + Configuration.value(:verification_resend_cooldown_seconds).seconds
          },
          "$inc" => { "resend_count" => 1 }
        },
        return_document: :after
      )
      unless updated
        challenge = reload_challenge(challenge)
        return ServiceResult.failure(code: :expired) unless challenge
        return ServiceResult.failure(code: :resend_limit) if challenge.resend_count >= Configuration.value(:verification_max_resends)
        return ServiceResult.failure(code: :cooldown) if challenge.resend_after && challenge.resend_after > now

        return ServiceResult.failure(code: :expired)
      end

      AuthenticationMailer.verification_code(email: pending_registration.email, code: code).deliver_now
      AuditService.record(event_type: "verification_code_resent", ip_address: ip_address)

      ServiceResult.success(value: pending_registration, code: :verification_sent)
    rescue Net::SMTPError, SocketError, Timeout::Error, IOError, SystemCallError => error
      Rails.logger.error("Verification email delivery failed (#{error.class})")
      ServiceResult.failure(code: :delivery_failed)
    end

    def self.verify(pending_registration:, code:, ip_address:)
      allowed = RateLimiter.allow?(
        key: "verification:#{pending_registration.id}:#{ip_address}",
        limit: Configuration.value(:verification_max_attempts),
        window: 1.hour
      )
      return ServiceResult.failure(code: :rate_limited) unless allowed

      challenge = EmailVerification.where(
        pending_registration_id: pending_registration.id,
        consumed_at: nil
      ).order_by(created_at: :desc).first
      return ServiceResult.failure(code: :expired) unless challenge
      return ServiceResult.failure(code: :expired) if challenge.expires_at <= Time.current
      return ServiceResult.failure(code: :attempt_limit) if challenge.attempts >= Configuration.value(:verification_max_attempts)

      candidate = code.to_s.strip.upcase
      valid_format = candidate.match?(/\A[A-Z0-9]+\z/) &&
        candidate.length == Configuration.value(:verification_code_length)
      digest = valid_format ? Cryptography.digest(candidate) : nil

      consumed = if digest
        EmailVerification.where(
          id: challenge.id,
          code_digest: digest,
          consumed_at: nil,
          :expires_at.gt => Time.current,
          :attempts.lt => Configuration.value(:verification_max_attempts)
        ).update_all(consumed_at: Time.current)
      else
        0
      end

      if consumed.zero?
        now = Time.current
        attempted = EmailVerification.collection.find_one_and_update(
          {
            "_id" => challenge.id,
            "consumed_at" => nil,
            "expires_at" => { "$gt" => now },
            "attempts" => { "$lt" => Configuration.value(:verification_max_attempts) }
          },
          { "$inc" => { "attempts" => 1 } },
          return_document: :after
        )
        challenge = reload_challenge(challenge)
        return ServiceResult.failure(code: :expired) unless challenge
        return ServiceResult.failure(code: :expired) if challenge.consumed_at
        return ServiceResult.failure(code: :expired) if challenge.expires_at <= now

        AuditService.record(
          event_type: "verification_code_rejected",
          ip_address: ip_address,
          metadata: { attempt_count: challenge.attempts }
        )
        return ServiceResult.failure(
          code: attempted.nil? || challenge.attempts >= Configuration.value(:verification_max_attempts) ? :attempt_limit : :invalid_code
        )
      end

      create_verified_user(pending_registration, ip_address)
    end

    def self.create_verified_user(pending_registration, ip_address)
      return ServiceResult.failure(code: :expired) if pending_registration.expires_at <= Time.current

      user = User.create!(
        name: pending_registration.full_name,
        full_name: pending_registration.full_name,
        email: pending_registration.email,
        normalized_email: pending_registration.normalized_email,
        password_digest: pending_registration.password_digest,
        role: pending_registration.role,
        email_verified: true,
        email_verified_at: Time.current,
        password_changed_at: Time.current,
        account_status: pending_registration.role == "participant" ? "active" : "pending_approval"
      )
      AuditService.record(event_type: "registration_verified", target: user, ip_address: ip_address)
      pending_registration.destroy

      ServiceResult.success(value: user, code: :verified)
    rescue Mongo::Error::OperationFailure => error
      raise unless error.code == 11_000

      pending_registration.destroy
      ServiceResult.failure(code: :unavailable)
    end
    private_class_method :create_verified_user

    def self.reload_challenge(challenge)
      challenge.reload
    rescue Mongoid::Errors::DocumentNotFound
      nil
    end
    private_class_method :reload_challenge
  end
end
