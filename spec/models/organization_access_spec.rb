require "rails_helper"

RSpec.describe "Organization access and invitations" do
  it "grants management only to the stored owner or authorized membership" do
    owner_id = BSON::ObjectId.new
    owner = double(id: owner_id)
    organization = Organization.new(owner_id: owner_id)

    expect(organization.can_manage?(owner)).to be(true)
    expect(organization.can_manage?(nil)).to be(false)
    expect(organization.can_edit_events?(nil)).to be(false)
  end

  it "accepts only the matching unexpired single-use invitation token" do
    token = SecureRandom.urlsafe_base64(32)
    invitation = OrganizationInvitation.new(
      email: "member@example.com",
      token_digest: Authentication::Cryptography.digest(token),
      expires_at: 1.hour.from_now
    )

    expect(invitation.valid_token?(token)).to be(true)
    expect(invitation.valid_token?("incorrect-token")).to be(false)
    invitation.expires_at = 1.minute.ago
    expect(invitation.valid_token?(token)).to be(false)
  end
end
