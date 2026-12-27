class Submission
  include ApplicationModel

  STATUSES = %w[draft submitted under_review revision_requested resubmitted accepted_for_evaluation rejected withdrawn].freeze

  field :title, type: String
  field :description, type: String
  field :repository_url, type: String
  field :demo_url, type: String
  field :presentation_url, type: String
  field :status, type: String, default: "draft"
  field :version, type: Integer, default: 1
  field :snapshot, type: Hash, default: -> { {} }
  field :file_media_ids, type: Array, default: -> { [] }
  field :submitted_at, type: Time
  field :revision_reason, type: String
  field :revision_deadline, type: Time
  field :previous_submission_id, type: BSON::ObjectId

  field :is_demo, type: Mongoid::Boolean, default: false

  belongs_to :team, optional: true
  belongs_to :project, optional: true
  belongs_to :participant, class_name: "User", optional: true
  belongs_to :hackathon
  has_many :evaluations

  validates :title, presence: true
  validates :status, inclusion: { in: STATUSES }
  validates :version, numericality: { only_integer: true, greater_than: 0 }
  validate :has_project_owner
  index({ hackathon_id: 1, status: 1 })
  index({ project_id: 1, version: 1 }, { unique: true, partial_filter_expression: { project_id: { "$type" => "objectId" } } })
  index({ team_id: 1, submitted_at: -1 })

  private

  def has_project_owner
    errors.add(:base, "must belong to a participant or team") unless participant_id || team_id
    errors.add(:project, "must belong to this hackathon") if project && project.hackathon_id != hackathon_id
  end
end
