class SupportTicket
  include ApplicationModel

  STATUSES = %w[open in_progress waiting resolved closed].freeze
  PRIORITIES = %w[low normal high urgent].freeze

  field :subject, type: String
  field :description, type: String
  field :category, type: String
  field :status, type: String, default: "open"
  field :priority, type: String, default: "normal"
  field :resolution, type: String
  field :assigned_at, type: Time
  field :resolved_at, type: Time

  belongs_to :requester, class_name: "User", optional: true
  belongs_to :assignee, class_name: "User", optional: true

  validates :subject, :description, presence: true
  validates :status, inclusion: { in: STATUSES }
  validates :priority, inclusion: { in: PRIORITIES }
  index({ status: 1, priority: 1, created_at: -1 })
end
