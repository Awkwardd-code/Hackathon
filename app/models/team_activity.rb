class TeamActivity
  include ApplicationModel

  field :action, type: String
  field :details, type: Hash, default: -> { {} }

  belongs_to :team
  belongs_to :actor, class_name: "User", optional: true

  validates :action, presence: true
  index({ team_id: 1, created_at: -1 })
end
