require "rails_helper"

RSpec.describe Authentication::SessionService do
  let(:now) { Time.zone.parse("2026-12-26 10:00:00") }
  let(:user) { double(id: BSON::ObjectId.new, session_version: 0) }
  let(:session_record) { double(id: BSON::ObjectId.new) }
  let(:remember_record) { double(expires_at: now + 30.days) }

  before do
    allow(Time).to receive(:current).and_return(now)
    allow(Authentication::Configuration).to receive(:value).with(:session_duration_days).and_return(7)
    allow(Authentication::Configuration).to receive(:value).with(:remember_me_duration_days).and_return(30)
    allow(Authentication::Cryptography).to receive(:secure_token).and_return("opaque-token")
    allow(Authentication::Cryptography).to receive(:digest).with("opaque-token").and_return("token-digest")
    allow(Authentication::AuditService).to receive(:record)
    allow(AuthenticationSession).to receive(:create!).and_return(session_record)
  end

  it "creates a remember-me token with a fixed original lifetime" do
    expect(RememberToken).to receive(:create!).with(
      hash_including(
        expires_at: now + 30.days,
        family_expires_at: now + 30.days
      )
    ).and_return(remember_record)

    result = described_class.create(
      user: user,
      ip_address: "127.0.0.1",
      user_agent: "Desktop browser",
      remember_me: true
    )

    expect(result).to be_success
    expect(result.value[:remember_token]).to eq(remember_record)
  end

  it "does not extend the original expiry when rotating a remember-me token" do
    family_expires_at = now + 2.days
    expect(RememberToken).to receive(:create!).with(
      hash_including(
        expires_at: family_expires_at,
        family_expires_at: family_expires_at
      )
    ).and_return(remember_record)

    result = described_class.create(
      user: user,
      ip_address: "127.0.0.1",
      user_agent: "Desktop browser",
      remember_me: true,
      remember_me_expires_at: family_expires_at
    )

    expect(result).to be_success
  end
end
