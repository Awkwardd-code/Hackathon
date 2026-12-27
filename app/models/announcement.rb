class Announcement
  include ApplicationModel

  field :title, type: String
  field :slug, type: String
  field :body, type: String
  field :published_at, type: Time
  field :visibility, type: String, default: "public"
  field :is_demo, type: Mongoid::Boolean, default: false

  belongs_to :organization, optional: true
  belongs_to :hackathon, optional: true
  validates :title, presence: true
  validates :title, length: { maximum: 120 }
  validates :body, length: { maximum: 10_000 }, allow_blank: true
  validates :slug, presence: true, uniqueness: true
  validates :visibility, inclusion: { in: %w[public participants judges] }
  before_validation :suggest_slug
  validate :published_announcement_has_body

  index({ slug: 1 }, { unique: true })
  index({ hackathon_id: 1, published_at: -1 })

  def self.publicly_visible
    published_hackathon_ids = Hackathon.publicly_visible.pluck(:id)
    approved_organization_ids = Organization.where(status: "approved").pluck(:id)
    where(
      :published_at.ne => nil,
      :published_at.lte => Time.current,
      visibility: "public",
      is_demo: { "$ne" => true }
    ).any_of(
      { hackathon_id: nil, organization_id: nil },
      { :hackathon_id.in => published_hackathon_ids },
      { hackathon_id: nil, :organization_id.in => approved_organization_ids }
    )
  end

  private

  def suggest_slug
    return if slug.present? || title.blank?

    base = title.parameterize.presence || "announcement"
    candidate = base
    suffix = 2
    while self.class.where(slug: candidate).where(:id.ne => id).exists?
      candidate = "#{base}-#{suffix}"
      suffix += 1
    end
    self.slug = candidate
  end

  def published_announcement_has_body
    errors.add(:body, "is required before publication") if published_at.present? && body.blank?
  end
end
