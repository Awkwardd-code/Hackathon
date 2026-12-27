class PasswordReset
  include ApplicationModel

  field :token_digest, type: String
  field :expires_at, type: Time
  field :consumed_at, type: Time
  field :requested_ip, type: String

  belongs_to :user

  validates :token_digest, :expires_at, presence: true
  index({ token_digest: 1 }, { unique: true })
  index({ expires_at: 1 }, { expire_after_seconds: 0 })
  index({ user_id: 1, consumed_at: 1 })
end
