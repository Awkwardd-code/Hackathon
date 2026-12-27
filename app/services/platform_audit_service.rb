class PlatformAuditService
  def self.record!(actor:, action:, entity:, details: {}, ip_address: nil)
    PlatformAuditLog.create!(
      actor:,
      action:,
      entity_type: entity.class.name,
      entity_id: entity.id&.to_s,
      details:,
      ip_address:
    )
  end
end
