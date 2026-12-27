require "rails_helper"

RSpec.describe "Media uploads", type: :request do
  let(:modern_browser) { "Mozilla/5.0 Chrome/131.0.0.0 Safari/537.36" }

  it "requires an authenticated account" do
    allow_any_instance_of(ApplicationController).to receive(:current_user).and_return(nil)

    post "/media", params: { purpose: "profile_image" }, headers: { "User-Agent" => modern_browser }

    expect(response).to redirect_to(login_path)
  end

  it "rejects a purpose that is not permitted for the signed-in role" do
    user = double(id: BSON::ObjectId.new, role: "participant", account_status: "active")
    allow_any_instance_of(ApplicationController).to receive(:current_user).and_return(user)
    expect(Media::UploadService).not_to receive(:call)

    post "/media", params: { purpose: "hackathon_cover" }, headers: { "User-Agent" => modern_browser }

    expect(response).to have_http_status(:forbidden)
    expect(response.parsed_body["error"]).to eq("role_not_permitted")
  end
end
