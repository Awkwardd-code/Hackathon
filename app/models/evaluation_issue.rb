class EvaluationIssue
  include ApplicationModel

  STATUSES = %w[open reviewing resolved dismissed].freeze

  field :category, type: String
  field :description, type: String
  field :severity, type: String
  field :status, type: String, default: "open"

  belongs_to :evaluation
  belongs_to :judge
  belongs_to :submission

  validates :category, :description, presence: true
  validates :status, inclusion: { in: STATUSES }
  index({ submission_id: 1, status: 1 })
end
