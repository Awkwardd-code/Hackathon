module Authentication
  class RoleAssignmentService
    PUBLIC_ROLES = %w[participant organization judge].freeze

    def self.assign(actor:, user:, role:, reason: nil, ip_address: nil)
      return ServiceResult.failure(code: :forbidden) unless actor&.role == "administrator"
      return ServiceResult.failure(code: :self_change) if actor.id == user.id
      return ServiceResult.failure(code: :invalid_role) unless User::ROLES.include?(role.to_s)
      return ServiceResult.failure(code: :reason_required) if reason.to_s.strip.blank?

      new_role = role.to_s
      new_status = if %w[organization judge].include?(new_role) && user.account_status == "active"
        "pending_approval"
      else
        user.account_status
      end

      old_role = user.role
      user.update!(role: new_role, account_status: new_status)
      SessionService.revoke_all(user: user, ip_address: ip_address) if old_role != new_role
      AuditService.record(
        event_type: "account_role_changed",
        actor: actor,
        target: user,
        ip_address: ip_address,
        metadata: { from: old_role, to: new_role, reason: reason.to_s.strip.truncate(240) }
      )
      ServiceResult.success(value: user)
    end

    def self.bootstrap_first_admin(email:)
      normalized_email = email.to_s.strip.downcase
      return ServiceResult.failure(code: :bootstrap_disabled) unless ENV["ADMIN_BOOTSTRAP_ENABLED"] == "true"
      return ServiceResult.failure(code: :admin_exists) if User.where(role: "administrator").exists?

      user = User.where(normalized_email: normalized_email, email_verified: true, account_status: "active").first
      return ServiceResult.failure(code: :user_not_found) unless user

      old_role = user.role
      user.update!(role: "administrator")
      AuditService.record(
        event_type: "administrator_bootstrapped",
        target: user,
        metadata: { from: old_role, to: "administrator" }
      )
      ServiceResult.success(value: user)
    end
  end
end
