class Score
  include Mongoid::Document

  field :criterion, type: String
  field :value, type: Float

  embedded_in :evaluation
  validates :criterion, :value, presence: true
end
