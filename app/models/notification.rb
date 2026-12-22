class Notification
  include ApplicationModel

  field :title, type: String
  field :body, type: String
  field :read, type: Boolean, default: false

  belongs_to :user
  index({ user_id: 1, read: 1 })
end
