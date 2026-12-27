class AuthenticationSession
  include ApplicationModel

  field :token_digest, type: String
  field :last_activity_at, type: Time
  field :expires_at, type: Time
  field :revoked_at, type: Time
  field :ip_address, type: String
  field :user_agent, type: String
  field :device_information, type: String
  field :session_version, type: Integer, default: 0

  belongs_to :user

  validates :token_digest, :expires_at, presence: true
  index({ token_digest: 1 }, { unique: true })
  index({ user_id: 1, revoked_at: 1, expires_at: 1 })
  index({ expires_at: 1 }, { expire_after_seconds: 0 })
end
