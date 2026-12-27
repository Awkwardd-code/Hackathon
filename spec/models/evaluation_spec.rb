require "rails_helper"

RSpec.describe Evaluation do
  it "rejects an evaluation whose submission is outside the judge's assigned hackathon" do
    assigned_hackathon = Hackathon.new(title: "Assigned event")
    other_hackathon = Hackathon.new(title: "Private event")
    judge_user = User.new(
      full_name: "Judge",
      email: "judge@example.com",
      provider: "spec",
      provider_uid: "judge",
      role: "judge",
      account_status: "active"
    )
    judge = Judge.new(user: judge_user, hackathon: assigned_hackathon)
    team = Team.new(name: "Private team", hackathon: other_hackathon)
    submission = Submission.new(title: "Private submission", team: team, hackathon: other_hackathon)

    evaluation = described_class.new(judge: judge, submission: submission)

    expect(evaluation).not_to be_valid
    expect(evaluation.errors[:submission]).to include("must belong to the judge's assigned hackathon")
  end
end
