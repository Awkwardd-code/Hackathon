require "rails_helper"

RSpec.describe Authentication::EmailVerificationService do
  it "does not evaluate a code after the challenge attempt limit is reached" do
    pending_registration = double(id: "pending-id")
    challenge = double(
      id: "challenge-id",
      expires_at: 1.minute.from_now,
      attempts: 5
    )
    criteria = double
    ordered = double(first: challenge)
    allow(Authentication::RateLimiter).to receive(:allow?).and_return(true)
    expect(EmailVerification).to receive(:where)
      .with(pending_registration_id: "pending-id", consumed_at: nil)
      .and_return(criteria)
    expect(criteria).to receive(:order_by).and_return(ordered)
    expect(EmailVerification).not_to receive(:collection)

    result = described_class.verify(
      pending_registration: pending_registration,
      code: "NEXORA1!",
      ip_address: "127.0.0.1"
    )

    expect(result.code).to eq(:attempt_limit)
  end
end
