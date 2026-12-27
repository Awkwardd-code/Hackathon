class Evaluation
  include ApplicationModel

  field :feedback, type: String
  field :strengths, type: String
  field :weaknesses, type: String
  field :improvement_suggestions, type: String
  field :recommendation, type: String
  field :status, type: String, default: "draft"
  field :weighted_score, type: Float
  field :criteria_version, type: String
  field :submission_version, type: Integer
  field :final_submitted_at, type: Time

  belongs_to :judge
  belongs_to :submission
  embeds_many :scores

  validates :status, inclusion: { in: %w[draft submitted finalized withdrawn reopened revision_requested] }
  validate :submission_matches_judge_hackathon

  index({ judge_id: 1, submission_id: 1 }, { unique: true })

  private

  def submission_matches_judge_hackathon
    return unless judge && submission
    return if judge.hackathon_id == submission.hackathon_id

    errors.add(:submission, "must belong to the judge's assigned hackathon")
  end
end
