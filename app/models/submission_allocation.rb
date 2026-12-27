class SubmissionAllocation
  include ApplicationModel

  STATUSES = %w[assigned accepted in_progress submitted revision_requested reassigned withdrawn completed].freeze

  field :status, type: String, default: "assigned"
  field :submission_version, type: Integer
  field :due_at, type: Time
  field :notes, type: String
  field :conflict_status, type: String, default: "clear"
  field :completed_at, type: Time

  belongs_to :submission
  belongs_to :judge
  belongs_to :hackathon

  validates :status, inclusion: { in: STATUSES }
  validates :submission_version, numericality: { only_integer: true, greater_than: 0 }, allow_nil: true
  index({ judge_id: 1, submission_id: 1 }, { unique: true })
  index({ hackathon_id: 1, status: 1 })
end
