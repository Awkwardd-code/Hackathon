class Team
  include ApplicationModel

  field :name, type: String
  field :slug, type: String
  field :description, type: String
  field :logo_media_id, type: BSON::ObjectId
  field :leader_id, type: BSON::ObjectId
  field :member_count, type: Integer, default: 0
  field :status, type: String, default: "active"
  field :is_demo, type: Mongoid::Boolean, default: false

  belongs_to :hackathon
  belongs_to :leader, class_name: "User", optional: true
  has_many :team_members
  has_many :registrations
  has_many :submissions
  has_many :activities, class_name: "TeamActivity"

  validates :name, presence: true
  validates :status, inclusion: { in: %w[active archived] }
  validates :slug, uniqueness: { scope: :hackathon_id }, allow_blank: true
  before_validation :assign_slug

  index({ hackathon_id: 1, slug: 1 }, { unique: true, partial_filter_expression: { slug: { "$type" => "string" } } })
  index({ hackathon_id: 1, leader_id: 1 })

  def reserve_member_slot!(limit:)
    return false unless persisted? && status == "active"

    ensure_member_count!
    filter = { "_id" => id, "status" => "active" }
    if limit
      filter["$or"] = [
        { "member_count" => { "$exists" => false } },
        { "member_count" => { "$lt" => limit.to_i } }
      ]
    end
    self.class.collection.find_one_and_update(
      filter,
      { "$inc" => { "member_count" => 1 } },
      return_document: :after
    ).present?
  end

  def release_member_slot!
    return false unless persisted?

    self.class.collection.update_one(
      { "_id" => id, "member_count" => { "$gt" => 0 } },
      { "$inc" => { "member_count" => -1 } }
    ).modified_count == 1
  end

  private

  def ensure_member_count!
    current = self.class.collection.find({ "_id" => id }, projection: { "member_count" => 1 }).first
    return if current&.key?("member_count")

    count = TeamMember.where(team_id: id, status: "active").count
    self.class.collection.update_one(
      { "_id" => id, "member_count" => { "$exists" => false } },
      { "$set" => { "member_count" => count } }
    )
  end

  def assign_slug
    return if slug.present? || name.blank?

    base = name.parameterize.presence || "team"
    candidate = base
    suffix = 2
    while self.class.where(hackathon_id: hackathon_id, slug: candidate).where(:id.ne => id).exists?
      candidate = "#{base}-#{suffix}"
      suffix += 1
    end
    self.slug = candidate
  end
end
