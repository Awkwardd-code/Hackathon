class Announcement
  include ApplicationModel

  field :title, type: String
  field :body, type: String
  field :published_at, type: Time

  belongs_to :hackathon, optional: true
  validates :title, presence: true
end
