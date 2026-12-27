class AuthenticationAuditLog
  include ApplicationModel

  field :event_type, type: String
  field :actor_user_id, type: BSON::ObjectId
  field :target_user_id, type: BSON::ObjectId
  field :ip_address, type: String
  field :metadata, type: Hash, default: -> { {} }

  validates :event_type, presence: true
  index({ target_user_id: 1, created_at: -1 })
  index({ actor_user_id: 1, created_at: -1 })
  index({ event_type: 1, created_at: -1 })
end
