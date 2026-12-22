class Submission
  include ApplicationModel

  field :title, type: String
  field :description, type: String
  field :repository_url, type: String
  field :demo_url, type: String
  field :status, type: String, default: "draft"

  belongs_to :team
  belongs_to :hackathon
  has_many :evaluations

  validates :title, presence: true
  index({ hackathon_id: 1, status: 1 })
end
