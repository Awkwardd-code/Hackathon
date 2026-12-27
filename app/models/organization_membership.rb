class OrganizationMembership
  include ApplicationModel

  ROLES = %w[admin manager editor viewer].freeze

  field :role, type: String, default: "editor"
  field :joined_at, type: Time

  belongs_to :organization
  belongs_to :user

  validates :role, inclusion: { in: ROLES }
  validates :user_id, uniqueness: { scope: :organization_id }
  before_validation :set_joined_at, on: :create

  index({ organization_id: 1, user_id: 1 }, { unique: true })
  index({ user_id: 1, role: 1 })

  private

  def set_joined_at
    self.joined_at ||= Time.current
  end
end
