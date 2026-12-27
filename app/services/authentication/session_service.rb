module Authentication
  class SessionService
    def self.create(user:, ip_address:, user_agent:, remember_me: false, remember_me_expires_at: nil)
      now = Time.current
      token = Cryptography.secure_token
      authentication_session = AuthenticationSession.create!(
        user: user,
        token_digest: Cryptography.digest(token),
        last_activity_at: now,
        expires_at: now + Configuration.value(:session_duration_days).days,
        ip_address: ip_address,
        user_agent: user_agent.to_s.truncate(512),
        device_information: device_information(user_agent),
        session_version: user.session_version
      )

      remember_token = nil
      if remember_me
        raw_remember_token = Cryptography.secure_token
        family_expires_at = remember_me_expires_at || now + Configuration.value(:remember_me_duration_days).days
        remember_token = RememberToken.create!(
          user: user,
          token_digest: Cryptography.digest(raw_remember_token),
          expires_at: [ now + Configuration.value(:remember_me_duration_days).days, family_expires_at ].min,
          family_expires_at: family_expires_at,
          last_used_at: now,
          session_version: user.session_version
        )
      end

      AuditService.record(event_type: "session_created", target: user, ip_address: ip_address)
      ServiceResult.success(
        value: {
          authentication_session: authentication_session,
          token: token,
          remember_token: remember_token,
          raw_remember_token: raw_remember_token
        }
      )
    end

    def self.revoke(authentication_session, ip_address: nil)
      return unless authentication_session && authentication_session.revoked_at.nil?

      authentication_session.update!(revoked_at: Time.current)
      AuditService.record(
        event_type: "session_revoked",
        target: authentication_session.user,
        ip_address: ip_address
      )
    end

    def self.revoke_all(user:, ip_address: nil, increment_version: true)
      now = Time.current
      user.inc(session_version: 1) if increment_version
      AuthenticationSession.where(user_id: user.id, revoked_at: nil).update_all(revoked_at: now)
      RememberToken.where(user_id: user.id, revoked_at: nil).update_all(revoked_at: now)
      AuditService.record(event_type: "all_sessions_revoked", target: user, ip_address: ip_address)
    end

    def self.device_information(user_agent)
      value = user_agent.to_s
      return "Unknown device" if value.blank?
      return "Mobile device" if value.match?(/Mobile|Android|iPhone/i)
      return "Tablet device" if value.match?(/iPad|Tablet/i)

      "Desktop browser"
    end
    private_class_method :device_information
  end
end
