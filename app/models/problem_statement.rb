class ProblemStatement
  include ApplicationModel

  field :title, type: String
  field :description, type: String

  belongs_to :hackathon
  validates :title, presence: true
end
