class ConflictDeclaration
  include ApplicationModel

  STATUSES = %w[pending accepted rejected].freeze

  field :category, type: String
  field :explanation, type: String
  field :review_status, type: String, default: "pending"
  field :administrator_decision, type: String
  field :reviewed_at, type: Time

  belongs_to :judge
  belongs_to :hackathon
  belongs_to :submission, optional: true
  belongs_to :participant, class_name: "User", optional: true
  belongs_to :team, optional: true

  validates :category, :explanation, presence: true
  validates :review_status, inclusion: { in: STATUSES }
  index({ judge_id: 1, hackathon_id: 1, submission_id: 1 })
end
