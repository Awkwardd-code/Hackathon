class Judge
  include ApplicationModel

  field :specialization, type: String

  belongs_to :user
  belongs_to :hackathon
  has_many :evaluations

  index({ hackathon_id: 1, user_id: 1 }, { unique: true })
end
