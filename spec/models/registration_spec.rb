require "rails_helper"

RSpec.describe Registration do
  it "rejects a team that belongs to a different hackathon" do
    registered_hackathon = Hackathon.new(title: "Registered event")
    other_hackathon = Hackathon.new(title: "Different event")
    user = User.new(
      full_name: "Participant",
      email: "participant@example.com",
      provider: "spec",
      provider_uid: "participant",
      role: "participant",
      account_status: "active"
    )
    team = Team.new(name: "Other team", hackathon: other_hackathon)

    registration = described_class.new(
      user: user,
      hackathon: registered_hackathon,
      team: team,
      status: "confirmed"
    )

    expect(registration).not_to be_valid
    expect(registration.errors[:team]).to include("must belong to the registered hackathon")
  end
end
