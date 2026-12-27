class Score
  include Mongoid::Document

  field :criterion, type: String
  field :value, type: Float
  field :weight, type: Float
  field :minimum, type: Float
  field :maximum, type: Float
  field :required, type: Mongoid::Boolean, default: false

  embedded_in :evaluation
  validates :criterion, :value, presence: true
end
