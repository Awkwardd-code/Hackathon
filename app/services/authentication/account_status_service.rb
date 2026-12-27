module Authentication
  class AccountStatusService
    TRANSITIONS = {
      "pending_approval" => %w[active rejected],
      "active" => %w[suspended deactivated],
      "suspended" => %w[active deactivated],
      "rejected" => %w[deactivated],
      "deactivated" => []
    }.freeze

    def self.transition(actor:, user:, status:, reason: nil, ip_address: nil)
      return ServiceResult.failure(code: :forbidden) unless actor&.role == "administrator"
      return ServiceResult.failure(code: :self_change) if actor.id == user.id

      next_status = status.to_s
      allowed = TRANSITIONS.fetch(user.account_status, [])
      return ServiceResult.failure(code: :invalid_transition) unless allowed.include?(next_status)
      return ServiceResult.failure(code: :reason_required) if reason.to_s.strip.blank?

      previous_status = user.account_status
      user.update!(account_status: next_status)
      SessionService.revoke_all(user: user, ip_address: ip_address) if %w[suspended deactivated rejected].include?(next_status)
      AuditService.record(
        event_type: "account_status_changed",
        actor: actor,
        target: user,
        ip_address: ip_address,
        metadata: { from: previous_status, to: next_status, reason: reason.to_s.truncate(240) }
      )
      ServiceResult.success(value: user)
    end
  end
end
