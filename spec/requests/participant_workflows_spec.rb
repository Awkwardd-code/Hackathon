require "rails_helper"

RSpec.describe "Participant workflows", type: :request do
  let(:modern_browser) { "Mozilla/5.0 Chrome/131.0.0.0 Safari/537.36" }
  let(:participant) do
    double(
      id: BSON::ObjectId.new,
      role: "participant",
      account_status: "active",
      full_name: "NEXORA Participant",
      username: "participant",
      email: "participant@example.com",
      profile_image: nil,
      notification_preferences: {},
      timezone: "UTC",
      preferred_language: "en"
    )
  end
  let(:empty_criteria) do
    criteria = double("empty Mongoid criteria")
    allow(criteria).to receive(:where).and_return(criteria)
    allow(criteria).to receive(:order_by).and_return(criteria)
    allow(criteria).to receive(:limit).and_return(criteria)
    allow(criteria).to receive(:to_a).and_return([])
    allow(criteria).to receive(:pluck).and_return([])
    allow(criteria).to receive(:first).and_return(nil)
    allow(criteria).to receive(:count).and_return(0)
    allow(criteria).to receive(:exists?).and_return(false)
    criteria
  end

  before do
    allow_any_instance_of(ApplicationController).to receive(:current_user).and_return(participant)
  end

  it "renders the project draft start page when no confirmed registration exists" do
    allow(Registration).to receive(:where).and_return(empty_criteria)
    allow(TeamMember).to receive(:where).and_return(empty_criteria)

    get new_participant_project_path, headers: { "User-Agent" => modern_browser }

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("A confirmed registration is required")
    expect(response.body).to include("Create a project draft")
  end

  it "renders the team creation page when no team hackathons are open" do
    allow(Hackathon).to receive(:publicly_visible).and_return(empty_criteria)

    get new_participant_team_path, headers: { "User-Agent" => modern_browser }

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("No team registrations are open")
  end

  it "renders the registration form for a published team hackathon" do
    hackathon = Hackathon.new(
      title: "NEXORA Team Challenge",
      participation_settings: {
        "mode" => "teams",
        "eligibility" => "Open to active participants.",
        "registration_questions" => [ "What will you build?" ],
        "required_documents" => []
      }
    )
    criteria = empty_criteria
    allow(criteria).to receive(:first).and_return(hackathon)
    allow(Hackathon).to receive(:publicly_visible).and_return(criteria)
    allow(TeamMember).to receive(:where).and_return(empty_criteria)
    allow(Team).to receive(:where).and_return(empty_criteria)
    allow(HackathonEligibilityService).to receive(:call)
      .and_return(Authentication::ServiceResult.success(value: {}, code: :eligible))

    get participant_new_hackathon_registration_path(hackathon.id), headers: { "User-Agent" => modern_browser }

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Submit registration")
    expect(response.body).to include("I confirm that I meet the eligibility requirements above.")
    expect(response.body).to include("Create a team")
  end
end
