class User
  include ApplicationModel

  field :name, type: String
  field :email, type: String
  field :password_digest, type: String
  field :role, type: String, default: "participant"

  validates :email, presence: true, uniqueness: true
  index({ email: 1 }, { unique: true })
end
