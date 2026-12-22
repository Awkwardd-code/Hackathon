class TeamMember
  include ApplicationModel

  field :role, type: String, default: "member"

  belongs_to :team
  belongs_to :user

  index({ team_id: 1, user_id: 1 }, { unique: true })
end
