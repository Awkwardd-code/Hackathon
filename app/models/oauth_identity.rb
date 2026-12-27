class OAuthIdentity
  include ApplicationModel

  field :provider, type: String
  field :provider_uid, type: String
  field :email, type: String
  field :normalized_email, type: String
  field :email_verified, type: Mongoid::Boolean, default: false
  field :expires_at, type: Time
  field :linked_at, type: Time

  belongs_to :user, optional: true

  before_validation do
    self.normalized_email = email.to_s.strip.downcase
  end

  validates :provider, :provider_uid, :email, presence: true
  index({ provider: 1, provider_uid: 1 }, { unique: true })
  index({ normalized_email: 1, user_id: 1 })
  index({ expires_at: 1 }, { expire_after_seconds: 0 })
end
