class Hackathon
  include ApplicationModel

  field :title, type: String
  field :description, type: String
  field :mode, type: String
  field :status, type: String, default: "draft"
  field :starts_at, type: Time
  field :ends_at, type: Time

  belongs_to :organization
  has_many :teams
  has_many :problem_statements
  has_many :announcements
  has_many :event_schedules

  validates :title, presence: true
  index({ organization_id: 1, status: 1 })
end
