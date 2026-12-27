require "rails_helper"

RSpec.describe MediaAccessService do
  let(:asset_id) { BSON::ObjectId.new }
  let(:team_id) { BSON::ObjectId.new }
  let(:former_member_id) { BSON::ObjectId.new }
  let(:organization) { double(status: "approved") }
  let(:hackathon) { double(organization_id: BSON::ObjectId.new) }
  let(:project) { double(team_id: team_id, owner_id: former_member_id, hackathon: hackathon) }
  let(:asset) { double(id: asset_id, user_id: former_member_id, purpose: "project_document", persisted?: true) }
  let(:member) { double(id: former_member_id, role: "participant") }

  before do
    allow(Project).to receive(:any_of).and_return([ project ])
    allow(Organization).to receive(:for_user).and_return(double(where: double(exists?: false)))
  end

  it "denies a former team member access to a private project document they uploaded" do
    allow(TeamMember).to receive(:where).and_return(double(exists?: false))

    expect(described_class.allowed?(asset:, user: member)).to be(false)
  end

  it "allows an active team member to access the team's private project document" do
    allow(TeamMember).to receive(:where).and_return(double(exists?: true))

    expect(described_class.allowed?(asset:, user: member)).to be(true)
  end
end
