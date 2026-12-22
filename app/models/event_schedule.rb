class EventSchedule
  include ApplicationModel

  field :title, type: String
  field :starts_at, type: Time
  field :ends_at, type: Time
  field :location, type: String

  belongs_to :hackathon
  validates :title, presence: true
end
