class Project
  include ApplicationModel

  STATUSES = %w[draft submitted archived].freeze

  field :title, type: String
  field :slug, type: String
  field :short_description, type: String
  field :description, type: String
  field :problem_statement, type: String
  field :proposed_solution, type: String
  field :innovation, type: String
  field :technical_implementation, type: String
  field :technology_stack, type: Array, default: -> { [] }
  field :target_audience, type: String
  field :expected_impact, type: String
  field :repository_url, type: String
  field :demo_url, type: String
  field :presentation_url, type: String
  field :video_url, type: String
  field :cover_media_id, type: BSON::ObjectId
  field :image_media_ids, type: Array, default: -> { [] }
  field :document_media_ids, type: Array, default: -> { [] }
  field :status, type: String, default: "draft"
  field :is_demo, type: Mongoid::Boolean, default: false

  belongs_to :hackathon
  belongs_to :owner, class_name: "User"
  belongs_to :team, optional: true
  has_many :submissions

  validates :title, presence: true, length: { maximum: 160 }
  validates :short_description, length: { maximum: 300 }, allow_blank: true
  validates :description, length: { maximum: 20_000 }, allow_blank: true
  validates :status, inclusion: { in: STATUSES }
  validates :slug, uniqueness: { scope: :hackathon_id }, allow_blank: true
  validate :team_matches_hackathon
  validate :validate_urls
  before_validation :assign_slug

  index({ hackathon_id: 1, owner_id: 1, team_id: 1 }, { unique: true })
  index(
    { hackathon_id: 1, team_id: 1 },
    { unique: true, partial_filter_expression: { team_id: { "$type" => "objectId" } } }
  )
  index({ hackathon_id: 1, slug: 1 }, { unique: true, partial_filter_expression: { slug: { "$type" => "string" } } })

  private

  def assign_slug
    return if slug.present? || title.blank?

    base = title.parameterize.presence || "project"
    candidate = base
    suffix = 2
    while self.class.where(hackathon_id: hackathon_id, slug: candidate).where(:id.ne => id).exists?
      candidate = "#{base}-#{suffix}"
      suffix += 1
    end
    self.slug = candidate
  end

  def team_matches_hackathon
    return unless team && hackathon
    return if team.hackathon_id == hackathon_id

    errors.add(:team, "must belong to this hackathon")
  end

  def validate_urls
    %i[repository_url demo_url presentation_url video_url].each do |attribute|
      value = public_send(attribute)
      next if value.blank?

      uri = URI.parse(value)
      errors.add(attribute, "must be an HTTP or HTTPS URL") unless %w[http https].include?(uri.scheme) && uri.host.present?
    rescue URI::InvalidURIError
      errors.add(attribute, "must be a valid URL")
    end
  end
end
