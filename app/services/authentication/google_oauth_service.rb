module Authentication
  class GoogleOAuthService
    def self.authenticate(auth:, ip_address:)
      return ServiceResult.failure(code: :provider_unavailable) unless Rails.application.config.x.google_oauth_enabled

      identity_data = verified_identity(auth)
      return ServiceResult.failure(code: :unverified_email) unless identity_data

      identity = OAuthIdentity.where(provider: "google_oauth2", provider_uid: identity_data[:uid]).first
      user = identity&.user
      if user
        return ServiceResult.failure(code: :invalid_account) unless user.authenticated_status?

        AuditService.record(event_type: "oauth_login_succeeded", target: user, ip_address: ip_address)
        return ServiceResult.success(value: user)
      end

      user = User.where(normalized_email: identity_data[:email]).first ||
        User.where(email: identity_data[:email]).first
      if user
        return ServiceResult.failure(code: :account_link_required) unless user.email_verified?
        return ServiceResult.failure(code: :invalid_account) unless user.authenticated_status?

        linked_identity = OAuthIdentity.where(user_id: user.id, provider: "google_oauth2").first
        return ServiceResult.failure(code: :identity_conflict) if linked_identity && linked_identity.provider_uid != identity_data[:uid]

        user.full_name = identity_data[:name] if user.full_name.blank?
        user.profile_image = identity_data[:image] if user.profile_image.blank? && identity_data[:image].present?
        user.save! if user.changed?
      else
        user = User.create!(
          full_name: identity_data[:name],
          email: identity_data[:email],
          role: "participant",
          provider: "google_oauth2",
          provider_uid: identity_data[:uid],
          profile_image: identity_data[:image],
          email_verified: true,
          email_verified_at: Time.current,
          account_status: "active"
        )
      end

      OAuthIdentity.create!(
        user: user,
        provider: "google_oauth2",
        provider_uid: identity_data[:uid],
        email: identity_data[:email],
        email_verified: true,
        linked_at: Time.current
      )
      AuditService.record(event_type: "oauth_account_linked", target: user, ip_address: ip_address)
      ServiceResult.success(value: user)
    rescue Mongo::Error::OperationFailure => error
      raise unless error.code == 11_000

      identity = OAuthIdentity.where(provider: "google_oauth2", provider_uid: identity_data&.dig(:uid)).first
      return ServiceResult.failure(code: :unavailable) unless identity&.user&.authenticated_status?

      ServiceResult.success(value: identity.user)
    end

    def self.verified_identity(auth)
      return unless auth.is_a?(Hash) && auth["provider"] == "google_oauth2"

      info = auth["info"] || {}
      raw_info = (auth["extra"] || {})["raw_info"] || {}
      email = info["email"].to_s.strip.downcase
      raw_email = raw_info["email"].to_s.strip.downcase
      uid = auth["uid"].to_s
      verified = raw_info["email_verified"] == true || raw_info["verified_email"] == true
      name = info["name"].to_s.strip
      return unless verified && uid.present? && email == raw_email && email.match?(/\A[^@\s]+@[^@\s]+\.[^@\s]+\z/)

      {
        uid: uid,
        email: email,
        name: (name.presence || email.split("@", 2).first.tr("._-", " ").titleize).truncate(120),
        image: info["image"].to_s.truncate(2048).presence
      }
    end
    private_class_method :verified_identity
  end
end
