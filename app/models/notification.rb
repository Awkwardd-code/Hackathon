class Notification
  include ApplicationModel

  field :title, type: String
  field :body, type: String
  field :notification_type, type: String
  field :related_type, type: String
  field :related_id, type: BSON::ObjectId
  field :action_url, type: String
  field :delivery_status, type: String, default: "queued"
  field :read, type: Boolean, default: false
  field :deduplication_key, type: String

  belongs_to :user
  index({ user_id: 1, read: 1 })
  index({ related_type: 1, related_id: 1, notification_type: 1 })
  index(
    { deduplication_key: 1 },
    { unique: true, partial_filter_expression: { deduplication_key: { "$type" => "string" } } }
  )
end
