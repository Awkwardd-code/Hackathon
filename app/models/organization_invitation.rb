class OrganizationInvitation
  include ApplicationModel

  field :email, type: String
  field :token_digest, type: String
  field :role, type: String, default: "editor"
  field :expires_at, type: Time
  field :accepted_at, type: Time
  field :revoked_at, type: Time
  field :delivery_status, type: String, default: "queued"
  field :invited_by_id, type: BSON::ObjectId

  belongs_to :organization
  belongs_to :invited_by, class_name: "User"

  validates :email, presence: true, format: { with: /\A[^@\s]+@[^@\s]+\.[^@\s]+\z/ }
  validates :token_digest, presence: true, uniqueness: true
  validates :role, inclusion: { in: OrganizationMembership::ROLES - [ "admin" ] }
  before_validation :normalize_email
  before_validation :set_token_and_expiry, on: :create

  index({ token_digest: 1 }, { unique: true })
  index({ organization_id: 1, email: 1, accepted_at: 1 })
  index({ expires_at: 1 })

  def self.issue!(organization:, invited_by:, email:, role:)
    invitation = new(organization:, invited_by:, email:, role:)
    raw_token = SecureRandom.urlsafe_base64(32)
    invitation.token_digest = Authentication::Cryptography.digest(raw_token)
    invitation.save!
    [ invitation, raw_token ]
  end

  def accept!(user:, raw_token:)
    return false unless valid_token?(raw_token)
    return false unless user.email.to_s.casecmp?(email)
    return false unless user.role == "organization"

    OrganizationMembership.find_or_create_by!(organization:, user:) do |membership|
      membership.role = role
    end
    self.class.where(
      id: id,
      token_digest: token_digest,
      accepted_at: nil,
      revoked_at: nil
    ).where(:expires_at.gt => Time.current).update_all(accepted_at: Time.current) == 1
  end

  def valid_token?(raw_token)
    accepted_at.nil? && revoked_at.nil? && expires_at&.future? &&
      ActiveSupport::SecurityUtils.secure_compare(
        token_digest,
        Authentication::Cryptography.digest(raw_token.to_s)
      )
  end

  private

  def normalize_email
    self.email = email.to_s.strip.downcase
  end

  def set_token_and_expiry
    self.expires_at ||= 7.days.from_now
    self.token_digest ||= Authentication::Cryptography.digest(SecureRandom.urlsafe_base64(32))
  end
end
