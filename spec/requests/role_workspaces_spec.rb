require "rails_helper"

RSpec.describe "Organization and judge workspaces", type: :request do
  let(:modern_browser) { "Mozilla/5.0 Chrome/131.0.0.0 Safari/537.36" }

  let(:empty_criteria) do
    criteria = double("empty Mongoid criteria")
    allow(criteria).to receive(:order_by).and_return(criteria)
    allow(criteria).to receive(:to_a).and_return([])
    criteria
  end

  let(:organization_user) do
    double(
      id: BSON::ObjectId.new,
      role: "organization",
      account_status: "active",
      full_name: "Organization Account",
      email: "organization@example.com"
    )
  end

  let(:judge_user) do
    double(
      id: BSON::ObjectId.new,
      role: "judge",
      account_status: "active",
      full_name: "Judge Account",
      email: "judge@example.com"
    )
  end

  it "requires authentication for both workspace roots" do
    [ "/organization/dashboard", "/judge/dashboard" ].each do |path|
      get path, headers: { "User-Agent" => modern_browser }
      expect(response).to redirect_to(login_path)
    end
  end

  it "renders organization workspace pages in its isolated layout" do
    allow_any_instance_of(ApplicationController).to receive(:current_user).and_return(organization_user)
    [ Organization, Hackathon, Submission, Team, TeamMember, Judge, Announcement, Registration ].each do |model|
      allow(model).to receive(:where).and_return(empty_criteria)
    end

    [
      [ "/organization/dashboard", "Organization overview" ],
      [ "/organization/hackathons", "My hackathons" ],
      [ "/organization/hackathons/new", "Create a hackathon" ],
      [ "/organization/registrations", "Registrations" ],
      [ "/organization/participants", "Participants" ],
      [ "/organization/teams", "Teams" ],
      [ "/organization/invitations", "Invitations" ],
      [ "/organization/submissions", "Submissions" ],
      [ "/organization/judges", "Judges" ],
      [ "/organization/judging", "Judging progress" ],
      [ "/organization/results", "Results & rankings" ],
      [ "/organization/announcements", "Announcements" ],
      [ "/organization/analytics", "Performance analytics" ],
      [ "/organization/profile", "Organization profile" ],
      [ "/organization/team-members", "Team members" ],
      [ "/organization/verification", "Verification" ],
      [ "/organization/settings", "Organization settings" ],
      [ "/organization/notifications", "Notifications" ],
      [ "/organization/security", "Security" ],
      [ "/organization/help", "Help & support" ]
    ].each do |path, title|
      get path, headers: { "User-Agent" => modern_browser }
      expect(response).to have_http_status(:ok), "expected #{path} to render"
      expect(response.body).to include('class="workspace-dashboard org-workspace"')
      expect(response.body).to include("workspace_dashboards-")
      expect(response.body).not_to include("home-")
      expect(CGI.unescapeHTML(response.body)).to include(title)
      if path == "/organization/hackathons/new"
        expect(response.body).to include('class="hackathon-card hackathon-card--preview"')
        expect(response.body).to include('data-media-upload-purpose-value="hackathon_cover"')
        expect(response.body).to include("Public event page preview")
      end
    end
  end

  it "renders judge workspace pages in its isolated layout" do
    allow_any_instance_of(ApplicationController).to receive(:current_user).and_return(judge_user)
    [ Judge, Evaluation ].each { |model| allow(model).to receive(:where).and_return(empty_criteria) }

    [
      [ "/judge/dashboard", "Judge overview" ],
      [ "/judge/hackathons", "My hackathons" ],
      [ "/judge/submissions", "Assigned submissions" ],
      [ "/judge/reviews/completed", "Saved evaluations" ],
      [ "/judge/revisions", "Revision reviews" ],
      [ "/judge/statistics", "Review statistics" ],
      [ "/judge/history", "Evaluation history" ],
      [ "/judge/profile", "My profile" ],
      [ "/judge/availability", "Expertise & availability" ],
      [ "/judge/notifications", "Notifications" ],
      [ "/judge/settings", "Account settings" ],
      [ "/judge/help", "Help & support" ]
    ].each do |path, title|
      get path, headers: { "User-Agent" => modern_browser }
      expect(response).to have_http_status(:ok), "expected #{path} to render"
      expect(response.body).to include('class="workspace-dashboard judge-workspace"')
      expect(response.body).to include("workspace_dashboards-")
      expect(response.body).not_to include("home-")
      expect(CGI.unescapeHTML(response.body)).to include(title)
    end
  end

  it "prevents each role from opening the other role's workspace" do
    allow_any_instance_of(ApplicationController).to receive(:current_user).and_return(organization_user)
    get "/judge/dashboard", headers: { "User-Agent" => modern_browser }
    expect(response).to have_http_status(:forbidden)

    allow_any_instance_of(ApplicationController).to receive(:current_user).and_return(judge_user)
    get "/organization/dashboard", headers: { "User-Agent" => modern_browser }
    expect(response).to have_http_status(:forbidden)
  end

  it "returns not found for records outside the signed-in workspace" do
    allow_any_instance_of(ApplicationController).to receive(:current_user).and_return(organization_user)
    [ Organization, Hackathon, Submission, Team, TeamMember, Judge, Announcement, Registration ].each do |model|
      allow(model).to receive(:where).and_return(empty_criteria)
    end
    get "/organization/hackathons/not-owned", headers: { "User-Agent" => modern_browser }
    expect(response).to have_http_status(:not_found)
    get "/organization/submissions/not-owned", headers: { "User-Agent" => modern_browser }
    expect(response).to have_http_status(:not_found)

    allow_any_instance_of(ApplicationController).to receive(:current_user).and_return(judge_user)
    [ Judge, Evaluation ].each { |model| allow(model).to receive(:where).and_return(empty_criteria) }
    get "/judge/submissions/not-assigned/review", headers: { "User-Agent" => modern_browser }
    expect(response).to have_http_status(:not_found)
  end
end
