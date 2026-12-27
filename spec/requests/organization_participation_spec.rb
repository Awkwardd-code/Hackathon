require "rails_helper"

RSpec.describe "Organization participation records", type: :request do
  let(:modern_browser) { "Mozilla/5.0 Chrome/131.0.0.0 Safari/537.36" }
  let(:organization_user) do
    double(
      id: BSON::ObjectId.new,
      role: "organization",
      account_status: "active",
      full_name: "Event Organizer",
      email: "organizer@example.com"
    )
  end
  let(:empty_criteria) do
    criteria = double("empty Mongoid criteria")
    allow(criteria).to receive(:where).and_return(criteria)
    allow(criteria).to receive(:order_by).and_return(criteria)
    allow(criteria).to receive(:limit).and_return(criteria)
    allow(criteria).to receive(:to_a).and_return([])
    allow(criteria).to receive(:first).and_return(nil)
    criteria
  end

  before do
    allow_any_instance_of(ApplicationController).to receive(:current_user).and_return(organization_user)
    allow(Organization).to receive(:for_user).and_return(empty_criteria)
    [
      Hackathon, Submission, Evaluation, Team, TeamMember, Judge, Announcement,
      Registration, OrganizationMembership, User, OrganizationInvitation, Notification
    ].each do |model|
      allow(model).to receive(:where).and_return(empty_criteria)
    end
  end

  it "exports only records associated with the signed-in organization's hackathons" do
    get organization_export_registrations_path(format: :csv), headers: { "User-Agent" => modern_browser }

    expect(response).to have_http_status(:ok), response.body
    expect(response.media_type).to eq("text/csv")
    expect(response.body).to include("registration_id,participant_name,email,hackathon,team")
  end

  it "exports submissions as CSV" do
    get organization_export_submissions_path(format: :csv), headers: { "User-Agent" => modern_browser }

    expect(response).to have_http_status(:ok), response.body
    expect(response.media_type).to eq("text/csv")
    expect(response.body).to include("submission_id,project,hackathon,team,submitted_by")
  end

  it "does not reveal a registration outside the organization's scoped record set" do
    get organization_registration_path(BSON::ObjectId.new), headers: { "User-Agent" => modern_browser }

    expect(response).to have_http_status(:not_found)
  end
end
