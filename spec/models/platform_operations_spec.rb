require "rails_helper"

RSpec.describe "Platform operations models" do
  it "persists and reads a platform setting" do
    PlatformSetting.where(key: "spec_platform_name").delete
    setting = PlatformSetting.write!("spec_platform_name", "NEXORA Spec")

    expect(setting).to be_persisted
    expect(PlatformSetting.read("spec_platform_name")).to eq("NEXORA Spec")
  end

  it "validates support ticket workflow states" do
    ticket = SupportTicket.new(subject: "Help", description: "Details", status: "invalid")

    expect(ticket).not_to be_valid
    expect(ticket.errors[:status]).to be_present
  end
end
