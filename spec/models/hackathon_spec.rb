require "rails_helper"

RSpec.describe Hackathon do
  let(:criteria) do
    result = double("Mongoid validation criteria")
    allow(result).to receive(:where).and_return(result)
    allow(result).to receive(:exists?).and_return(false)
    allow(result).to receive(:update_all).and_return(1)
    result
  end

  before do
    allow(described_class).to receive(:where).and_return(criteria)
  end

  def build_hackathon(attributes = {})
    organization = Organization.new(name: "Build Studio", slug: "build-studio")
    described_class.new(
      {
        organization: organization,
        title: "Community Build",
        slug: "community-build",
        short_description: "Build for the community.",
        description: "A community-focused event.",
        category: "Community",
        mode: "online",
        event_url: "https://example.com/event",
        starts_at: 2.days.from_now,
        ends_at: 3.days.from_now,
        registration_opens_at: 6.hours.from_now,
        registration_closes_at: 1.day.from_now,
        submission_deadline: 3.days.from_now,
        judging_starts_at: 4.days.from_now,
        judging_deadline: 5.days.from_now,
        results_at: 6.days.from_now,
        judging_settings: { "criteria" => [ { "name" => "Impact", "weight" => 100 } ] },
        participation_settings: { "mode" => "teams", "minimum_team_size" => 2, "maximum_team_size" => 4 }
      }.merge(attributes)
    )
  end

  it "allows incomplete drafts but requires core details before submission" do
    draft = build_hackathon(title: nil, short_description: nil, description: nil, category: nil)
    expect(draft).to be_valid
    expect(draft.finalization_errors).to include("title is required", "category is required")
  end

  it "rejects invalid event date ordering and team configuration" do
    hackathon = build_hackathon(
      starts_at: 3.days.from_now,
      ends_at: 2.days.from_now,
      participation_settings: { "mode" => "teams", "minimum_team_size" => 5, "maximum_team_size" => 2 }
    )

    expect(hackathon).not_to be_valid
    expect(hackathon.errors[:ends_at]).to include("must be after the start time")
    expect(hackathon.errors[:participation_settings]).to include("must have valid minimum and maximum team sizes")
  end

  it "rejects judging criteria whose weights do not total one hundred" do
    hackathon = build_hackathon(
      judging_settings: {
        "criteria" => [
          { "name" => "Impact", "weight" => "40" },
          { "name" => "Execution", "weight" => "30" }
        ]
      },
      status: "pending_approval"
    )

    expect(hackathon).not_to be_valid
    expect(hackathon.errors[:judging_settings]).to include("criterion weights must total 100")
  end

  it "allows partial judging criteria in a draft but blocks submission until weights total one hundred" do
    hackathon = build_hackathon(
      judging_settings: { "criteria" => [ { "name" => "Impact", "weight" => "40" } ] }
    )

    expect(hackathon).to be_valid
    expect(hackathon.finalization_errors).to include("judging criterion weights must total 100")
  end

  it "records allowed lifecycle transitions and rejects duplicate decisions" do
    owner = User.new
    organization = build_hackathon.organization
    allow(organization).to receive(:owner).and_return(owner)
    hackathon = build_hackathon(status: "pending_approval", organization: organization)
    allow(hackathon).to receive(:persisted?).and_return(true)
    allow(hackathon).to receive(:valid?).and_return(true)
    allow(hackathon).to receive(:reload).and_return(hackathon)
    allow(HackathonModerationLog).to receive(:create!)
    allow(NotificationService).to receive(:notify)

    expect(hackathon.transition_to!("approved", actor: owner, note: "Looks good.")).to be(true)
    expect(hackathon.status).to eq("approved")
    expect(HackathonModerationLog).to have_received(:create!).with(
      hash_including(from_status: "pending_approval", to_status: "approved", note: "Looks good.")
    )
    expect(hackathon.transition_to!("approved", actor: owner)).to be(false)
  end
end
