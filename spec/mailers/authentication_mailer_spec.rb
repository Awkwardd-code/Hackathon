require "rails_helper"

RSpec.describe AuthenticationMailer do
  it "renders verification email in branded HTML and plain text" do
    email = described_class.verification_code(email: "member@example.com", code: "A1B2C3D4")

    expect(email.to).to eq([ "member@example.com" ])
    expect(email.subject).to eq("Verify your NEXORA email")
    expect(email.html_part.body.decoded).to include("NEXORA", "A1B2C3D4", "background:#0E1822")
    expect(email.text_part.body.decoded).to include("NEXORA", "A1B2C3D4")
  end

  it "renders password reset links in both email formats" do
    email = described_class.password_reset(email: "member@example.com", token: "one-time-reset-token")

    expect(email.html_part.body.decoded).to include("Choose a new password", "one-time-reset-token")
    expect(email.text_part.body.decoded).to include("Choose a new password", "one-time-reset-token")
  end
end
