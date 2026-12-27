class PlatformAuditLog
  include ApplicationModel

  field :action, type: String
  field :entity_type, type: String
  field :entity_id, type: String
  field :details, type: Hash, default: -> { {} }
  field :ip_address, type: String

  belongs_to :actor, class_name: "User", optional: true

  validates :action, :entity_type, presence: true
  index({ created_at: -1 })
  index({ entity_type: 1, entity_id: 1, created_at: -1 })
end
