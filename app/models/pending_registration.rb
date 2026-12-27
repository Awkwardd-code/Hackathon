class PendingRegistration
  include ApplicationModel

  field :full_name, type: String
  field :email, type: String
  field :normalized_email, type: String
  field :password_digest, type: String
  field :role, type: String
  field :terms_accepted, type: Mongoid::Boolean, default: false
  field :email_verified, type: Mongoid::Boolean, default: false
  field :provider, type: String
  field :provider_uid, type: String
  field :profile_image, type: String
  field :expires_at, type: Time

  has_one :email_verification, class_name: "EmailVerification", dependent: :delete_all

  before_validation do
    self.email = email.to_s.strip
    self.normalized_email = email.downcase
  end

  validates :full_name, presence: true, length: { maximum: 120 }
  validates :email, presence: true, format: { with: /\A[^@\s]+@[^@\s]+\.[^@\s]+\z/ }
  validates :normalized_email, presence: true
  validates :role, inclusion: { in: %w[participant organization judge] }, allow_nil: true
  validates :terms_accepted, acceptance: true, unless: :provider_registration?
  validates :expires_at, presence: true

  index({ normalized_email: 1 }, { unique: true, partial_filter_expression: { normalized_email: { "$type" => "string" } } })
  index({ expires_at: 1 }, { expire_after_seconds: 0 })

  def provider_registration?
    provider.present? && provider_uid.present?
  end
end
