class EmailVerification
  include ApplicationModel

  MAX_ATTEMPTS = 5

  field :pending_registration_id, type: BSON::ObjectId
  field :normalized_email, type: String
  field :code_digest, type: String
  field :expires_at, type: Time
  field :attempts, type: Integer, default: 0
  field :resend_count, type: Integer, default: 0
  field :resend_after, type: Time
  field :consumed_at, type: Time

  belongs_to :pending_registration, optional: true

  validates :normalized_email, :code_digest, :expires_at, presence: true
  validates :attempts, :resend_count, numericality: { greater_than_or_equal_to: 0 }

  index({ pending_registration_id: 1, created_at: -1 })
  index({ expires_at: 1 }, { expire_after_seconds: 0 })
end
