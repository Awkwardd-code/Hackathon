class Organization
  include ApplicationModel

  STATUSES = %w[pending approved rejected].freeze

  field :name, type: String
  field :slug, type: String
  field :description, type: String
  field :website_url, type: String
  field :logo_url, type: String
  field :logo_media_id, type: BSON::ObjectId
  field :country, type: String
  field :city, type: String
  field :social_links, type: Hash, default: -> { {} }
  field :settings, type: Hash, default: -> { {} }
  field :status, type: String, default: "pending"

  has_many :hackathons
  has_many :announcements
  has_many :memberships, class_name: "OrganizationMembership", dependent: :delete_all
  has_many :invitations, class_name: "OrganizationInvitation", dependent: :delete_all
  belongs_to :owner, class_name: "User", optional: true

  validates :name, presence: true
  validates :name, length: { maximum: 120 }
  validates :status, inclusion: { in: STATUSES }
  validates :slug, presence: true, uniqueness: true
  before_validation :suggest_slug

  index({ slug: 1 }, { unique: true })
  index({ owner_id: 1, status: 1 })

  def self.publicly_visible
    published_organization_ids = Hackathon.publicly_visible.distinct(:organization_id)
    where(:id.in => published_organization_ids)
  end

  def self.for_user(user)
    member_ids = OrganizationMembership.where(user_id: user.id).pluck(:organization_id)
    any_of({ owner_id: user.id }, { :id.in => member_ids })
  end

  def can_manage?(user)
    return false unless user&.id
    return true if owner_id.present? && owner_id == user.id

    memberships.where(user_id: user.id).where(:role.in => %w[admin manager]).exists?
  end

  def can_edit_events?(user)
    return false unless user&.id
    return true if can_manage?(user)

    memberships.where(user_id: user.id, role: "editor").exists?
  end

  private

  def suggest_slug
    return if slug.present? || name.blank?

    base = name.parameterize.presence || "organization"
    candidate = base
    suffix = 2
    while self.class.where(slug: candidate).where(:id.ne => id).exists?
      candidate = "#{base}-#{suffix}"
      suffix += 1
    end
    self.slug = candidate
  end
end
