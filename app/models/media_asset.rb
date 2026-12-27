class MediaAsset
  include ApplicationModel

  PURPOSES = %w[
    profile_image organization_logo hackathon_cover hackathon_logo hackathon_thumbnail announcement_image
    team_logo project_cover project_image project_document registration_document
  ].freeze

  field :purpose, type: String
  field :public_id, type: String
  field :secure_url, type: String
  field :resource_type, type: String, default: "image"
  field :format, type: String
  field :bytes, type: Integer
  field :width, type: Integer
  field :height, type: Integer

  belongs_to :user

  validates :purpose, inclusion: { in: PURPOSES }
  validates :resource_type, inclusion: { in: %w[image raw] }
  validates :public_id, presence: true, uniqueness: true
  validates :secure_url, format: { with: %r{\Ahttps://}i }
  validates :bytes, numericality: { greater_than: 0, less_than_or_equal_to: 10.megabytes }
  validate :resource_type_matches_purpose

  index({ public_id: 1 }, { unique: true })
  index({ user_id: 1, purpose: 1, created_at: -1 })

  private

  def resource_type_matches_purpose
    document = %w[project_document registration_document].include?(purpose)
    errors.add(:resource_type, "does not match the media purpose") unless resource_type == (document ? "raw" : "image")
    errors.add(:bytes, "must be 5 MB or smaller for images") if resource_type == "image" && bytes.to_i > 5.megabytes
    errors.add(:format, "must be a PDF") if document && format.to_s.downcase != "pdf"
  end
end
