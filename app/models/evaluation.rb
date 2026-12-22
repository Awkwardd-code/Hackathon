class Evaluation
  include ApplicationModel

  field :feedback, type: String

  belongs_to :judge
  belongs_to :submission
  embeds_many :scores
end
