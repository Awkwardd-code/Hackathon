require "rails_helper"

RSpec.describe "Organization hackathon management", type: :request do
  let(:modern_browser) { "Mozilla/5.0 Chrome/131.0.0.0 Safari/537.36" }
  let(:organization_user) do
    double(
      id: BSON::ObjectId.new,
      role: "organization",
      account_status: "active",
      full_name: "Event Organizer",
      name: "Event Organizer",
      email: "organizer@example.com"
    )
  end

  it "does not allow an organization to update another organization's hackathon" do
    target_hackathon_id = BSON::ObjectId.new
    event_criteria = double("owned hackathon criteria")
    organization_hackathons = double("organization hackathons")
    organization = double(
      can_edit_events?: true,
      hackathons: organization_hackathons
    )
    organizations = double("authorized organizations", first: organization)
    allow_any_instance_of(ApplicationController).to receive(:current_user).and_return(organization_user)
    allow(Organization).to receive(:for_user).with(organization_user).and_return(organizations)
    allow(organization_hackathons).to receive(:where).with(id: target_hackathon_id.to_s).and_return(event_criteria)
    allow(event_criteria).to receive(:first).and_return(nil)

    patch "/organization/hackathons/#{target_hackathon_id}",
      params: { hackathon: { title: "Attempted change" } },
      headers: { "User-Agent" => modern_browser, "Accept" => "application/json" }

    expect(response).to have_http_status(:not_found)
  end

  it "renders a private preview with the public event detail presentation" do
    event_id = BSON::ObjectId.new
    event = Hackathon.new(
      id: event_id,
      slug: "community-build",
      title: "Community Build",
      short_description: "Build for the community.",
      description: "A community-focused event.",
      mode: "hybrid",
      starts_at: 2.days.from_now,
      ends_at: 3.days.from_now
    )
    organization_hackathons = double("organization hackathons")
    allow(organization_hackathons).to receive(:where).with(id: event_id.to_s).and_return(
      double(first: event)
    )
    organization = double(name: "Build Studio", hackathons: organization_hackathons)
    organizations = double("authorized organizations", first: organization)
    allow_any_instance_of(ApplicationController).to receive(:current_user).and_return(organization_user)
    allow(Organization).to receive(:for_user).with(organization_user).and_return(organizations)

    get "/organization/hackathons/#{event_id}/preview",
      headers: { "User-Agent" => modern_browser }

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Private preview", "Community Build", "Hybrid")
    expect(response.body).to include("A community-focused event.")
  end

  it "shows a confirmation page for valid emailed invitation links" do
    token = "valid-invitation-token"
    invitation = double(
      valid_token?: true,
      email: organization_user.email,
      organization: double(name: "Build Studio")
    )
    invitation_criteria = double(first: invitation)
    allow_any_instance_of(ApplicationController).to receive(:current_user).and_return(organization_user)
    allow(OrganizationInvitation).to receive(:where).and_return(invitation_criteria)

    get "/organization/invitations/#{token}/accept",
      headers: { "User-Agent" => modern_browser }

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Join Build Studio", "Accept invitation")
    expect(response.body).to include('method="post"')
  end
end
