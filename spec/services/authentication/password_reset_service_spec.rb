require "rails_helper"

RSpec.describe Authentication::PasswordResetService do
  it "rejects empty and mismatched password reset submissions before database access" do
    result = described_class.reset(
      token: "",
      password: "correct-horse",
      password_confirmation: "correct-horse",
      ip_address: "127.0.0.1"
    )
    expect(result.code).to eq(:invalid_token)

    result = described_class.reset(
      token: "reset-token",
      password: "correct-horse",
      password_confirmation: "different-password",
      ip_address: "127.0.0.1"
    )
    expect(result.code).to eq(:password_mismatch)
  end

  it "rejects passwords outside bcrypt's supported length" do
    result = described_class.reset(
      token: "reset-token",
      password: "x" * 73,
      password_confirmation: "x" * 73,
      ip_address: "127.0.0.1"
    )

    expect(result.code).to eq(:weak_password)
  end
end
