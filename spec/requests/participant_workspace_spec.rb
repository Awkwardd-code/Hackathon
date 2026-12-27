require "rails_helper"

RSpec.describe "Participant workspace", type: :request do
  let(:modern_browser) { "Mozilla/5.0 Chrome/131.0.0.0 Safari/537.36" }

  let(:empty_criteria) do
    criteria = double("empty Mongoid criteria")
    allow(criteria).to receive(:where).and_return(criteria)
    allow(criteria).to receive(:any_of).and_return(criteria)
    allow(criteria).to receive(:order_by).and_return(criteria)
    allow(criteria).to receive(:skip).and_return(criteria)
    allow(criteria).to receive(:limit).and_return(criteria)
    allow(criteria).to receive(:count).and_return(0)
    allow(criteria).to receive(:pluck).and_return([])
    allow(criteria).to receive(:to_a).and_return([])
    allow(criteria).to receive(:first).and_return(nil)
    allow(criteria).to receive(:exists?).and_return(false)
    allow(criteria).to receive(:distinct).and_return([])
    criteria
  end

  let(:participant) do
    double(
      id: BSON::ObjectId.new,
      role: "participant",
      account_status: "active",
      full_name: "Nexora Participant",
      username: nil,
      email: "participant@example.com",
      bio: nil,
      phone_number: nil,
      profile_image: nil,
      profile_media_id: nil,
      timezone: "UTC",
      preferred_language: "en",
      notification_preferences: {},
      errors: double(any?: false, full_messages: []),
      authentication_sessions: empty_criteria
    )
  end

  it "requires authentication for every participant workspace page" do
    [
      "/dashboard",
      "/dashboard/hackathons",
      "/dashboard/registrations",
      "/dashboard/teams",
      "/dashboard/projects",
      "/dashboard/submissions",
      "/dashboard/learning",
      "/dashboard/achievements",
      "/dashboard/careers",
      "/dashboard/bounties",
      "/dashboard/notifications",
      "/dashboard/profile",
      "/dashboard/settings",
      "/dashboard/security",
      "/dashboard/activity"
    ].each do |path|
      get path, headers: { "User-Agent" => modern_browser }
      expect(response).to redirect_to(login_path), "expected #{path} to require a signed-in participant"
    end
  end

  it "renders all workspace sections in the isolated participant layout with account-scoped empty data" do
    allow_any_instance_of(ApplicationController).to receive(:current_user).and_return(participant)
    [ Notification, TeamMember, Team, Submission, Project, TeamActivity, ParticipantActivity, Hackathon, Organization, Registration, AuthenticationAuditLog, OAuthIdentity ].each do |model|
      allow(model).to receive(:where).and_return(empty_criteria)
    end
    [ Submission, Project ].each do |model|
      allow(model).to receive(:any_of).and_return(empty_criteria)
    end

    [
      [ "/dashboard", "Overview" ],
      [ "/dashboard/hackathons", "Explore hackathons" ],
      [ "/dashboard/registrations", "My registrations" ],
      [ "/dashboard/teams", "My teams" ],
      [ "/dashboard/projects", "My projects" ],
      [ "/dashboard/submissions", "Submissions" ],
      [ "/dashboard/learning", "Learning & skills" ],
      [ "/dashboard/achievements", "Achievements" ],
      [ "/dashboard/careers", "Careers" ],
      [ "/dashboard/bounties", "Bounties" ],
      [ "/dashboard/notifications", "Notifications" ],
      [ "/dashboard/profile", "My profile" ],
      [ "/dashboard/settings", "Account settings" ],
      [ "/dashboard/security", "Security" ],
      [ "/dashboard/activity", "Activity history" ]
    ].each do |path, title|
      get path, headers: { "User-Agent" => modern_browser }

      expect(response).to have_http_status(:ok), "expected #{path} to render"
      expect(response.body).to include('class="participant-dashboard"')
      expect(response.body).to include('class="pd-sidebar"')
      expect(response.body).to include("Loading dashboard page")
      expect(CGI.unescapeHTML(response.body)).to include(title)
    end
  end

  it "renders a missing hackathon as not found" do
    allow_any_instance_of(ApplicationController).to receive(:current_user).and_return(participant)
    allow(Notification).to receive(:where).and_return(empty_criteria)
    allow(Hackathon).to receive(:where).and_return(empty_criteria)
    allow(Organization).to receive(:where).and_return(empty_criteria)

    get "/dashboard/hackathons/not-a-record", headers: { "User-Agent" => modern_browser }

    expect(response).to have_http_status(:not_found)
  end

  it "does not attach another account's uploaded image to a profile" do
    user = User.new(
      full_name: "Nexora Participant",
      email: "participant@example.com",
      provider: "spec",
      provider_uid: "participant",
      role: "participant",
      account_status: "active",
      email_verified: true
    )
    asset_id = BSON::ObjectId.new.to_s
    criteria = double(first: nil)
    allow_any_instance_of(ApplicationController).to receive(:current_user).and_return(user)
    expect(MediaAsset).to receive(:where).with(
      id: asset_id,
      user_id: user.id,
      purpose: "profile_image"
    ).and_return(criteria)

    patch "/dashboard/profile",
      params: { profile_media_id: asset_id, profile_image: "https://example.com/other-user.png" },
      headers: { "User-Agent" => modern_browser }

    expect(response).to have_http_status(:unprocessable_content)
    expect(user.profile_image).to be_nil
    expect(response.body).to include("must be an image uploaded to your account")
  end

  it "saves only the URL from an uploaded asset owned by the account" do
    user = User.new(
      full_name: "Nexora Participant",
      email: "participant@example.com",
      provider: "spec",
      provider_uid: "participant",
      role: "participant",
      account_status: "active",
      email_verified: true
    )
    asset_id = BSON::ObjectId.new
    asset = double(id: asset_id, secure_url: "https://res.cloudinary.com/demo/image/upload/profile.png")
    criteria = double(first: asset)
    allow_any_instance_of(ApplicationController).to receive(:current_user).and_return(user)
    allow(MediaAsset).to receive(:where).with(
      id: asset_id.to_s,
      user_id: user.id,
      purpose: "profile_image"
    ).and_return(criteria)
    allow(user).to receive(:save).and_return(true)

    patch "/dashboard/profile",
      params: { profile_media_id: asset_id.to_s },
      headers: { "User-Agent" => modern_browser }

    expect(response).to redirect_to(dashboard_profile_path)
    expect(user.profile_media_id).to eq(asset_id)
    expect(user.profile_image).to eq(asset.secure_url)
  end
end
