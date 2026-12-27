class RememberToken
  include ApplicationModel

  field :token_digest, type: String
  field :expires_at, type: Time
  field :family_expires_at, type: Time
  field :last_used_at, type: Time
  field :revoked_at, type: Time
  field :session_version, type: Integer, default: 0

  belongs_to :user

  validates :token_digest, :expires_at, presence: true
  index({ token_digest: 1 }, { unique: true })
  index({ expires_at: 1 }, { expire_after_seconds: 0 })
  index({ user_id: 1, revoked_at: 1 })
end
