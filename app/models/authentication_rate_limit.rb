class AuthenticationRateLimit
  include ApplicationModel

  field :key_digest, type: String
  field :attempts, type: Integer, default: 0
  field :window_started_at, type: Time
  field :expires_at, type: Time

  validates :key_digest, :window_started_at, :expires_at, presence: true
  index({ key_digest: 1 }, { unique: true })
  index({ expires_at: 1 }, { expire_after_seconds: 0 })
end
