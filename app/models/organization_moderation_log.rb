class OrganizationModerationLog
  include ApplicationModel

  field :from_status, type: String
  field :to_status, type: String
  field :note, type: String

  belongs_to :organization
  belongs_to :actor, class_name: "User", optional: true

  validates :from_status, :to_status, presence: true
  index({ organization_id: 1, created_at: -1 })
end
