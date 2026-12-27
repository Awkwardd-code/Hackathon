require "rails_helper"

RSpec.describe HackathonEligibilityService do
  let(:user_id) { BSON::ObjectId.new }
  let(:hackathon_id) { BSON::ObjectId.new }
  let(:organization) { double(status: "approved") }
  let(:settings) do
    { "mode" => "individuals", "participant_limit" => 0, "waitlist_enabled" => false }
  end
  let(:user) do
    double(
      id: user_id,
      role: "participant",
      account_status: "active",
      authenticated_status?: true
    )
  end
  let(:hackathon) do
    double(
      id: hackathon_id,
      public?: true,
      organization: organization,
      registration_opens_at: 1.hour.ago,
      registration_closes_at: 1.hour.from_now,
      participation_settings: settings,
      participant_registration_count: 0
    )
  end

  before do
    registration_scope = double(exists?: false)
    allow(Registration).to receive(:where)
      .with(user_id: user_id, hackathon_id: hackathon_id)
      .and_return(registration_scope)
  end

  it "rejects registrations for an event that is no longer publicly available" do
    allow(hackathon).to receive(:public?).and_return(false)

    result = described_class.call(user:, hackathon:, participation_type: "individual")

    expect(result).not_to be_success
    expect(result.code).to eq(:event_unavailable)
  end

  it "does not let a participant register as a team without belonging to one" do
    allow(settings).to receive(:[]) { |key| key == "mode" ? "teams" : settings.fetch(key, nil) }

    result = described_class.call(user:, hackathon:, participation_type: "team")

    expect(result).not_to be_success
    expect(result.code).to eq(:invalid_team)
  end

  it "allows an eligible participant to waitlist when configured capacity is full" do
    allow(settings).to receive(:[]) do |key|
      { "mode" => "individuals", "participant_limit" => 1, "waitlist_enabled" => true }.fetch(key, nil)
    end
    allow(hackathon).to receive(:participant_registration_count).and_return(1)

    result = described_class.call(user:, hackathon:, participation_type: "individual")

    expect(result).to be_success
    expect(result.value).to include(waitlisted: true)
  end
end
