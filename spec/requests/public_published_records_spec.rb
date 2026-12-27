require "rails_helper"

RSpec.describe "Public record visibility", type: :request do
  let(:modern_browser) { "Mozilla/5.0 Chrome/131.0.0.0 Safari/537.36" }
  let(:criteria) do
    result = double("public visibility criteria")
    allow(result).to receive(:where).and_return(result)
    allow(result).to receive(:first).and_return(nil)
    allow(result).to receive(:order_by).and_return(result)
    allow(result).to receive(:to_a).and_return([])
    result
  end

  it "does not resolve a hackathon outside the published visibility scope" do
    allow(Hackathon).to receive(:publicly_visible).and_return(criteria)
    id = BSON::ObjectId.new.to_s

    get "/hackathons/#{id}", headers: { "User-Agent" => modern_browser }

    expect(response).to have_http_status(:not_found)
    expect(Hackathon).to have_received(:publicly_visible)
  end

  it "does not resolve an organization outside the approved-public scope" do
    allow(Organization).to receive(:publicly_visible).and_return(criteria)
    id = BSON::ObjectId.new.to_s

    get "/organizations/#{id}", headers: { "User-Agent" => modern_browser }

    expect(response).to have_http_status(:not_found)
    expect(Organization).to have_received(:publicly_visible)
  end

  it "does not resolve an unpublished announcement" do
    allow(Announcement).to receive(:publicly_visible).and_return(criteria)
    id = BSON::ObjectId.new.to_s

    get "/announcements/#{id}", headers: { "User-Agent" => modern_browser }

    expect(response).to have_http_status(:not_found)
    expect(Announcement).to have_received(:publicly_visible)
  end

  it "renders published hackathons as live events instead of illustrative samples" do
    id = BSON::ObjectId.new
    organization = double(name: "Approved Studio")
    hackathon = double(
      id: id,
      title: "Community Build Day",
      organization: organization,
      mode: "online",
      registration_opens_at: 1.day.ago,
      registration_closes_at: 2.days.from_now,
      starts_at: 3.days.from_now,
      ends_at: 4.days.from_now,
      tags: [ "Community" ],
      cover_image_url: nil,
      short_description: "Build together."
    )
    allow(Hackathon).to receive(:publicly_visible).and_return(criteria)
    allow(criteria).to receive(:first).and_return(hackathon)

    get "/hackathons/#{id}", headers: { "User-Agent" => modern_browser }

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Published event")
    expect(response.body).not_to include("illustrative listing")
  end

  it "renders the public organization and announcement index views using their visible scopes" do
    listing = double("public listing criteria")
    allow(listing).to receive(:order_by).and_return(listing)
    allow(listing).to receive(:to_a).and_return([])
    allow(Organization).to receive(:publicly_visible).and_return(listing)
    allow(Announcement).to receive(:publicly_visible).and_return(listing)

    get "/organizations", headers: { "User-Agent" => modern_browser }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Organizations")

    get "/announcements", headers: { "User-Agent" => modern_browser }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Latest")
  end

  it "renders public organization and announcement details from published records" do
    organization_id = BSON::ObjectId.new
    organization = double(id: organization_id, name: "Approved Studio", description: "A public builder community.")
    allow(Organization).to receive(:publicly_visible).and_return(criteria)
    allow(criteria).to receive(:first).and_return(organization)
    allow(Hackathon).to receive(:publicly_visible).and_return(criteria)

    get "/organizations/#{organization_id}", headers: { "User-Agent" => modern_browser }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Approved Studio")

    announcement = double(title: "Welcome", published_at: Time.current, body: "Build with care.", hackathon: nil)
    allow(Announcement).to receive(:publicly_visible).and_return(criteria)
    allow(criteria).to receive(:first).and_return(announcement)
    get "/announcements/#{BSON::ObjectId.new}", headers: { "User-Agent" => modern_browser }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Build with care.")
  end
end
