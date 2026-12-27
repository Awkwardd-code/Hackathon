class Judge
  include ApplicationModel

  field :specialization, type: String
  field :status, type: String, default: "pending"
  field :profile, type: Hash, default: -> { {} }
  field :availability, type: String, default: "available"
  field :profile_updated_at, type: Time
  field :profile_revision, type: Integer, default: 0

  belongs_to :user
  belongs_to :hackathon
  has_many :evaluations

  validates :status, inclusion: { in: %w[pending approved rejected suspended deactivated] }
  index({ hackathon_id: 1, user_id: 1 }, { unique: true })
  index({ user_id: 1, status: 1 })
end
