class User
  include ApplicationModel
  include ActiveModel::SecurePassword

  ROLES = %w[participant organization judge administrator].freeze
  ACCOUNT_STATUSES = %w[pending_verification pending_approval active suspended rejected deactivated].freeze

  field :name, type: String
  field :full_name, type: String
  field :email, type: String
  field :normalized_email, type: String
  field :username, type: String
  field :profile_image, type: String
  field :profile_media_id, type: BSON::ObjectId
  field :phone_number, type: String
  field :bio, type: String
  field :password_digest, type: String
  field :role, type: String, default: "participant"
  field :provider, type: String
  field :provider_uid, type: String
  field :email_verified, type: Mongoid::Boolean, default: false
  field :email_verified_at, type: Time
  field :account_status, type: String, default: "pending_verification"
  field :last_login_at, type: Time
  field :last_login_ip, type: String
  field :failed_login_attempts, type: Integer, default: 0
  field :locked_until, type: Time
  field :account_locked_at, type: Time
  field :timezone, type: String
  field :preferred_language, type: String, default: "en"
  field :notification_preferences, type: Hash, default: -> { {} }
  field :session_version, type: Integer, default: 0
  field :password_changed_at, type: Time

  has_many :authentication_sessions, class_name: "AuthenticationSession", dependent: :delete_all
  has_many :oauth_identities, class_name: "OAuthIdentity", dependent: :delete_all
  has_many :remember_tokens, class_name: "RememberToken", dependent: :delete_all
  has_many :media_assets, class_name: "MediaAsset", dependent: :nullify
  has_many :registrations
  has_many :team_memberships, class_name: "TeamMember", dependent: :delete_all
  has_many :team_invitations, class_name: "TeamInvitation", inverse_of: :invitee, dependent: :delete_all
  has_many :projects, class_name: "Project", inverse_of: :owner
  has_many :participant_activities, class_name: "ParticipantActivity", dependent: :delete_all
  belongs_to :profile_media, class_name: "MediaAsset", foreign_key: :profile_media_id, optional: true

  has_secure_password validations: false

  before_validation :normalize_identity

  validates :full_name, presence: true, length: { maximum: 120 }
  validates :email, presence: true, format: { with: /\A[^@\s]+@[^@\s]+\.[^@\s]+\z/ }
  validates :normalized_email, presence: true
  validates :role, inclusion: { in: ROLES }
  validates :account_status, inclusion: { in: ACCOUNT_STATUSES }
  validates :username, format: { with: /\A[a-z0-9_]{3,40}\z/ }, uniqueness: true, allow_blank: true
  validates :password, length: { minimum: 8 }, if: -> { password.present? }
  validates :password_digest, presence: true, unless: :oauth_account?

  index({ normalized_email: 1 }, { unique: true, partial_filter_expression: { normalized_email: { "$type" => "string" } } })
  index({ username: 1 }, { unique: true, partial_filter_expression: { username: { "$type" => "string" } } })
  index({ role: 1, account_status: 1 })

  def oauth_account?
    provider.present? && provider_uid.present?
  end

  def authenticated_status?
    email_verified? && %w[active pending_approval].include?(account_status)
  end

  private

  def normalize_identity
    self.full_name = name if full_name.blank? && name.present?
    self.name = full_name if name.blank? && full_name.present?
    self.email = email.to_s.strip
    self.normalized_email = email.downcase
    self.username = username.to_s.strip.downcase.presence
  end
end
