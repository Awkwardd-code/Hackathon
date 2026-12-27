require "rails_helper"

RSpec.describe "Health endpoints", type: :request do
  let(:database) { double("MongoDB database") }

  before do
    client = double(database: database)
    allow(Mongoid).to receive(:default_client).and_return(client)
    allow(database).to receive(:command).with(ping: 1).and_return({ "ok" => 1 })
  end

  it "reports readiness and optional integrations without exposing configuration" do
    allow(Authentication::Configuration).to receive(:smtp_configured?).and_return(true)
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:[]).with("CLOUDINARY_URL").and_return("cloudinary://private")

    get "/health/ready"

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq(
      "status" => "ok",
      "dependencies" => {
        "mongodb" => "available",
        "smtp" => "configured_not_verified",
        "cloudinary" => "configured_not_verified"
      }
    )
    expect(response.body).not_to include("private")
  end

  it "reports the database unavailable as a readiness failure" do
    allow(database).to receive(:command).with(ping: 1).and_raise(Mongo::Error::ConnectionUnavailable.new("offline"))

    get "/health"

    expect(response).to have_http_status(:service_unavailable)
    expect(response.parsed_body.dig("dependencies", "mongodb")).to eq("unavailable")
    expect(response.body).not_to include("offline")
  end

  it "keeps liveness independent of the database" do
    expect(database).not_to receive(:command)

    get "/health/live"

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq("status" => "alive")
  end
end
