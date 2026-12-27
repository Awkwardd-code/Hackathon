require "rails_helper"

RSpec.describe Authentication::PasswordPolicy do
  it "requires length, mixed case, a number, and a non-whitespace symbol" do
    expect(described_class.valid?("Nexora2026!")).to be(true)
    expect(described_class.valid?("nexora2026!")).to be(false)
    expect(described_class.valid?("Nexora 2026")).to be(false)
  end

  it "rejects passwords over bcrypt's 72-byte limit" do
    expect(described_class.valid?("Nexora2026!" + "x" * 61)).to be(true)
    expect(described_class.valid?("Nexora2026!" + "x" * 62)).to be(false)
  end
end
