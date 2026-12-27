class TeamMember
  include ApplicationModel

  ROLES = %w[leader member].freeze
  STATUSES = %w[active removed left].freeze

  field :role, type: String, default: "member"
  field :status, type: String, default: "active"
  field :hackathon_id, type: BSON::ObjectId

  belongs_to :team
  belongs_to :user

  index({ team_id: 1, user_id: 1 }, { unique: true })
  index(
    { hackathon_id: 1, user_id: 1 },
    { unique: true, partial_filter_expression: { hackathon_id: { "$type" => "objectId" }, status: "active" } }
  )

  validates :role, inclusion: { in: ROLES }
  validates :status, inclusion: { in: STATUSES }
  before_validation :assign_hackathon_id

  private

  def assign_hackathon_id
    self.hackathon_id ||= team&.hackathon_id
  end
end
