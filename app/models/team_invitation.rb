class TeamInvitation
  include ApplicationModel

  STATUSES = %w[pending accepted rejected expired revoked].freeze

  field :token_digest, type: String
  field :status, type: String, default: "pending"
  field :expires_at, type: Time
  field :responded_at, type: Time
  field :delivery_status, type: String, default: "queued"

  belongs_to :team
  belongs_to :hackathon
  belongs_to :inviter, class_name: "User"
  belongs_to :invitee, class_name: "User"

  validates :token_digest, presence: true, uniqueness: true
  validates :status, inclusion: { in: STATUSES }
  validate :team_matches_hackathon

  index({ token_digest: 1 }, { unique: true })
  index({ invitee_id: 1, status: 1, expires_at: 1 })
  index({ team_id: 1, invitee_id: 1 }, { unique: true, partial_filter_expression: { status: "pending" } })

  def valid_token?(token)
    status == "pending" && expires_at&.future? &&
      ActiveSupport::SecurityUtils.secure_compare(
        token_digest,
        Authentication::Cryptography.digest(token.to_s)
      )
  end

  private

  def team_matches_hackathon
    return unless team && hackathon
    return if team.hackathon_id == hackathon_id

    errors.add(:hackathon, "must match the team's hackathon")
  end
end
