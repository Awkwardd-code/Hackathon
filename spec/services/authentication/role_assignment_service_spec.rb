require "rails_helper"

RSpec.describe Authentication::RoleAssignmentService do
  let(:actor) { double(role: "administrator", id: "admin-id") }
  let(:user) { double(id: "user-id", account_status: "active", role: "participant") }

  before do
    allow(Authentication::SessionService).to receive(:revoke_all)
    allow(Authentication::AuditService).to receive(:record)
  end

  it "requires an audit reason before changing a role" do
    expect(user).not_to receive(:update!)
    result = described_class.assign(actor: actor, user: user, role: "judge")

    expect(result.code).to eq(:reason_required)
  end

  it "records the reason and revokes sessions when an administrator changes another account" do
    expect(user).to receive(:update!).with(role: "judge", account_status: "pending_approval")
    expect(Authentication::SessionService).to receive(:revoke_all).with(user: user, ip_address: "127.0.0.1")
    expect(Authentication::AuditService).to receive(:record).with(
      hash_including(
        event_type: "account_role_changed",
        actor: actor,
        target: user,
        metadata: { from: "participant", to: "judge", reason: "assigned for review" }
      )
    )

    result = described_class.assign(
      actor: actor,
      user: user,
      role: "judge",
      reason: " assigned for review ",
      ip_address: "127.0.0.1"
    )

    expect(result).to be_success
    expect(result.value).to equal(user)
  end
end
