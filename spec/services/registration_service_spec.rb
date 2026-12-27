require "rails_helper"

RSpec.describe RegistrationService do
  it "rejects passwords that do not meet the password policy before database access" do
    expect(User).not_to receive(:where)
    expect(Authentication::RateLimiter).not_to receive(:allow?)

    result = described_class.call(
      attributes: {
        full_name: "Nexora Member",
        email: "member@example.com",
        account_type: "participant",
        password: "weak-pass",
        password_confirmation: "weak-pass",
        terms_accepted: "1"
      },
      ip_address: "127.0.0.1"
    )

    expect(result.code).to eq(:invalid_input)
  end
end
