class Registration
  include ApplicationModel

  STATUSES = %w[pending confirmed waitlisted withdrawn rejected cancelled].freeze
  PARTICIPATION_TYPES = %w[individual team].freeze

  field :status, type: String, default: "pending"
  field :participation_type, type: String, default: "individual"
  field :answers, type: Hash, default: -> { {} }
  field :document_media_ids, type: Array, default: -> { [] }
  field :terms_accepted_at, type: Time
  field :eligibility_confirmed_at, type: Time
  field :is_demo, type: Mongoid::Boolean, default: false

  belongs_to :user
  belongs_to :hackathon
  belongs_to :team, optional: true

  validates :status, inclusion: { in: STATUSES }
  validates :participation_type, inclusion: { in: PARTICIPATION_TYPES }
  validate :validate_participation

  index({ hackathon_id: 1, user_id: 1 }, { unique: true })
  index({ user_id: 1, created_at: -1 })
  index({ hackathon_id: 1, status: 1 })

  private

  def validate_participation
    if team && hackathon && team.hackathon_id != hackathon_id
      errors.add(:team, "must belong to the registered hackathon")
    end

    if participation_type == "team"
      errors.add(:team, "is required for team registration") unless team
    elsif team
      errors.add(:team, "is not allowed for individual registration")
    end

    errors.add(:terms_accepted_at, "must be accepted") unless terms_accepted_at
    unless user&.role == "participant" && user.authenticated_status? && user.account_status == "active"
      errors.add(:user, "must be an active participant")
    end
  end
end
