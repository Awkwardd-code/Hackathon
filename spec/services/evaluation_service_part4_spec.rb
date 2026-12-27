require "rails_helper"

RSpec.describe EvaluationService do
  describe ".weighted_score" do
    it "normalizes criterion scores using their weights" do
      scores = [
        Score.new(criterion: "Innovation", value: 80, weight: 60, maximum: 100),
        Score.new(criterion: "Design", value: 50, weight: 40, maximum: 100)
      ]

      expect(described_class.weighted_score(scores)).to be_within(0.01).of(68)
    end
  end

  describe ".validate_scores" do
    it "rejects missing required scores and values outside configured ranges" do
      criteria = [
        { "name" => "Innovation", "minimum" => 0, "maximum" => 10, "required" => true },
        { "name" => "Design", "minimum" => 0, "maximum" => 10, "required" => false }
      ]

      errors = described_class.validate_scores(criteria, { "Innovation" => "11" })

      expect(errors).to include("Innovation must be between 0.0 and 10.0.")
    end
  end
end
