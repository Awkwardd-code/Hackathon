class Team
  include ApplicationModel

  field :name, type: String
  field :description, type: String

  belongs_to :hackathon
  has_many :team_members
  has_many :submissions

  validates :name, presence: true
  index({ hackathon_id: 1, name: 1 })
end
