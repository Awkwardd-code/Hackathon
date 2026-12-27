require "rails_helper"

RSpec.describe "Admin workspace", type: :request do
  let(:empty_criteria) do
    criteria = double("empty Mongoid criteria")
    allow(criteria).to receive(:count).and_return(0)
    allow(criteria).to receive(:order_by).and_return(criteria)
    allow(criteria).to receive(:limit).and_return(criteria)
    allow(criteria).to receive(:skip).and_return(criteria)
    allow(criteria).to receive(:to_a).and_return([])
    allow(criteria).to receive(:pluck).and_return([])
    allow(criteria).to receive(:where).and_return(criteria)
    allow(criteria).to receive(:any_of).and_return(criteria)
    criteria
  end

  let(:admin_user) do
    double(
      id: BSON::ObjectId.new,
      role: "administrator",
      account_status: "active",
      full_name: "Admin User",
      email: "admin@example.com"
    )
  end

  let(:account) do
    double(
      id: BSON::ObjectId.new,
      full_name: "Participant User",
      email: "participant@example.com",
      username: nil,
      role: "participant",
      account_status: "active",
      email_verified?: true,
      created_at: Time.current,
      last_login_at: nil,
      phone_number: nil,
      timezone: nil,
      preferred_language: "en",
      bio: nil
    )
  end

  before do
    allow_any_instance_of(ApplicationController).to receive(:current_user).and_return(admin_user)
    allow(Notification).to receive(:where).and_return(empty_criteria)
    allow(Registration).to receive(:order_by).and_return(empty_criteria)
  end

  it "requires an administrator for the workspace" do
    allow_any_instance_of(ApplicationController).to receive(:current_user).and_return(nil)

    get "/admin/registrations"

    expect(response).to redirect_to(login_path)
  end

  it "blocks organization accounts from admin moderation actions" do
    organization_user = double(role: "organization", account_status: "active")
    allow_any_instance_of(ApplicationController).to receive(:current_user).and_return(organization_user)

    post "/admin/hackathons/#{BSON::ObjectId.new}/approve"

    expect(response).to have_http_status(:forbidden)
  end

  it "renders the dashboard with its dedicated shell and truthful metrics" do
    allow(User).to receive(:count).and_return(0)
    allow(User).to receive(:where).and_return(empty_criteria)
    allow(Organization).to receive(:count).and_return(0)
    allow(Organization).to receive(:where).and_return(empty_criteria)
    allow(Hackathon).to receive(:count).and_return(0)
    allow(Hackathon).to receive(:where).and_return(empty_criteria)
    allow(Submission).to receive(:count).and_return(0)
    allow(Registration).to receive(:count).and_return(0)
    allow(Team).to receive(:count).and_return(0)
    allow(AuthenticationAuditLog).to receive(:order_by).and_return(empty_criteria)
    allow(Authentication::Configuration).to receive(:smtp_configured?).and_return(false)

    get "/admin/dashboard"

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('class="admin-body"')
    expect(response.body).to include("Platform statistics")
    expect(response.body).to include("Saved participant registrations")
    expect(response.body).to include("admin_dashboard-")
  end

  it "renders registration records without implying approval controls exist" do
    get "/admin/registrations"

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Registration records are available")
    expect(response.body).to include("Latest registrations")
    expect(response.body).to include("application and approval actions are not connected")
  end

  it "renders accessible account tabs on the user detail page" do
    allow(User).to receive(:find).and_return(account)
    allow(AuthenticationAuditLog).to receive(:where).and_return(empty_criteria)
    allow(AuthenticationSession).to receive(:where).and_return(empty_criteria)
    allow(TeamMember).to receive(:where).and_return(empty_criteria)
    allow(Team).to receive(:where).and_return(empty_criteria)
    allow(Submission).to receive(:where).and_return(empty_criteria)
    allow(Registration).to receive(:where).and_return(empty_criteria)
    allow(Organization).to receive(:where).and_return(empty_criteria)
    allow(Judge).to receive(:where).and_return(empty_criteria)

    get "/admin/users/#{account.id}"

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('data-controller="admin-tabs"')
    expect(response.body).to include('aria-controls="user-panel-security"')
    expect(response.body).to include("keydown->admin-tabs#keydown")
  end
end
