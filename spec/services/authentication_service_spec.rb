require "rails_helper"

RSpec.describe AuthenticationService do
  before do
    allow(Authentication::RateLimiter).to receive(:allow?).and_return(true)
  end

  it "normalizes email and returns the same credential error for an unknown user" do
    criteria = double(first: nil)
    expect(User).to receive(:where).with(normalized_email: "missing@example.com").and_return(criteria)
    expect(User).to receive(:where).with(email: "missing@example.com").and_return(criteria)

    result = described_class.authenticate(
      email: " Missing@Example.com ",
      password: "wrong-password",
      ip_address: "127.0.0.1"
    )

    expect(result.code).to eq(:invalid_credentials)
  end

  it "locks accounts after the configured number of failed password attempts" do
    user = double(
      authenticated_status?: true,
      locked_until: nil,
      authenticate: false,
      failed_login_attempts: 5,
      reload: nil
    )
    allow(user).to receive(:reload).and_return(user)
    criteria = double(first: user)
    allow(User).to receive(:where).with(normalized_email: "member@example.com").and_return(criteria)
    expect(user).to receive(:inc).with(failed_login_attempts: 1)
    expect(user).to receive(:update!).with(
      hash_including(locked_until: be_a(Time), account_locked_at: be_a(Time))
    )
    expect(Authentication::AuditService).to receive(:record).with(
      hash_including(event_type: "account_locked", target: user)
    )

    result = described_class.authenticate(
      email: "member@example.com",
      password: "incorrect",
      ip_address: "127.0.0.1"
    )

    expect(result.code).to eq(:invalid_credentials)
  end

  it "stops at the rate limit before looking up an account" do
    allow(Authentication::RateLimiter).to receive(:allow?).and_return(false)
    expect(User).not_to receive(:where)

    result = described_class.authenticate(
      email: "member@example.com",
      password: "any-password",
      ip_address: "127.0.0.1"
    )

    expect(result.code).to eq(:rate_limited)
  end
end
