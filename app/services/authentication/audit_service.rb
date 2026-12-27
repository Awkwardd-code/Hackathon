module Authentication
  class AuditService
    def self.record(event_type:, actor: nil, target: nil, ip_address: nil, metadata: {})
      AuthenticationAuditLog.create!(
        event_type: event_type,
        actor_user_id: actor&.id,
        target_user_id: target&.id,
        ip_address: ip_address,
        metadata: metadata
      )
    end
  end
end
