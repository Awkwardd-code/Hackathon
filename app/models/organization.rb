class Organization
  include ApplicationModel

  field :name, type: String
  field :description, type: String
  field :status, type: String, default: "pending"

  has_many :hackathons
  belongs_to :owner, class_name: "User", optional: true

  validates :name, presence: true
  index({ name: 1 })
end
