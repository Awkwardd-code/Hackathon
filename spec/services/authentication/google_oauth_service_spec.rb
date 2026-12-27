require "rails_helper"

RSpec.describe Authentication::GoogleOAuthService do
  it "rejects Google identity data when the email is unverified or inconsistent" do
    allow(Rails.application.config.x).to receive(:google_oauth_enabled).and_return(true)
    auth = {
      "provider" => "google_oauth2",
      "uid" => "provider-user-id",
      "info" => { "email" => "member@example.com" },
      "extra" => {
        "raw_info" => {
          "email" => "different@example.com",
          "email_verified" => true
        }
      }
    }
    expect(OAuthIdentity).not_to receive(:where)

    result = described_class.authenticate(auth: auth, ip_address: "127.0.0.1")

    expect(result.code).to eq(:unverified_email)
  end

  it "reports unavailable when Google sign-in is not configured" do
    allow(Rails.application.config.x).to receive(:google_oauth_enabled).and_return(false)
    expect(OAuthIdentity).not_to receive(:where)

    result = described_class.authenticate(auth: nil, ip_address: "127.0.0.1")

    expect(result.code).to eq(:provider_unavailable)
  end

  it "rejects linking a second Google identity to an existing account" do
    account_id = BSON::ObjectId.new
    user = double(
      id: account_id,
      email_verified?: true,
      authenticated_status?: true
    )
    existing_identity = double(provider_uid: "different-provider-user")
    allow(Rails.application.config.x).to receive(:google_oauth_enabled).and_return(true)
    allow(OAuthIdentity).to receive(:where).with(provider: "google_oauth2", provider_uid: "provider-user-id")
      .and_return(double(first: nil))
    allow(User).to receive(:where).with(normalized_email: "member@example.com").and_return(double(first: user))
    allow(OAuthIdentity).to receive(:where).with(user_id: account_id, provider: "google_oauth2")
      .and_return(double(first: existing_identity))
    expect(OAuthIdentity).not_to receive(:create!)

    result = described_class.authenticate(auth: verified_auth, ip_address: "127.0.0.1")

    expect(result.code).to eq(:identity_conflict)
  end

  def verified_auth
    {
      "provider" => "google_oauth2",
      "uid" => "provider-user-id",
      "info" => { "email" => "member@example.com", "name" => "Member" },
      "extra" => { "raw_info" => { "email" => "member@example.com", "email_verified" => true } }
    }
  end
end
