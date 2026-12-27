require "rails_helper"

RSpec.describe Authentication::AccountStatusService do
  let(:actor) { double(role: "administrator", id: "admin-id") }
  let(:user) { double(id: "user-id", account_status: "active") }

  before do
    allow(Authentication::SessionService).to receive(:revoke_all)
    allow(Authentication::AuditService).to receive(:record)
  end

  it "allows an administrator to suspend another account and revokes its sessions" do
    expect(user).to receive(:update!).with(account_status: "suspended")
    expect(Authentication::SessionService).to receive(:revoke_all).with(user: user, ip_address: "127.0.0.1")
    expect(Authentication::AuditService).to receive(:record).with(
      hash_including(
        event_type: "account_status_changed",
        actor: actor,
        target: user,
        metadata: { from: "active", to: "suspended", reason: "policy" }
      )
    )

    result = described_class.transition(
      actor: actor,
      user: user,
      status: "suspended",
      reason: "policy",
      ip_address: "127.0.0.1"
    )

    expect(result).to be_success
    expect(result.value).to equal(user)
  end

  it "rejects self changes and invalid state transitions" do
    result = described_class.transition(actor: actor, user: actor, status: "suspended")
    expect(result.code).to eq(:self_change)

    result = described_class.transition(actor: actor, user: user, status: "pending_verification")
    expect(result.code).to eq(:invalid_transition)
  end

  it "requires an audit reason before a valid status transition" do
    expect(user).not_to receive(:update!)
    result = described_class.transition(actor: actor, user: user, status: "suspended")

    expect(result.code).to eq(:reason_required)
  end

  it "rejects status changes from non-administrators" do
    result = described_class.transition(
      actor: double(role: "participant", id: "participant-id"),
      user: user,
      status: "suspended"
    )

    expect(result.code).to eq(:forbidden)
  end
end
