class ParticipantActivity
  include ApplicationModel

  field :action, type: String
  field :related_type, type: String
  field :related_id, type: BSON::ObjectId
  field :details, type: Hash, default: -> { {} }

  belongs_to :user
  belongs_to :team, optional: true
  belongs_to :hackathon, optional: true

  validates :action, presence: true
  index({ user_id: 1, created_at: -1 })
  index({ team_id: 1, created_at: -1 })
end
