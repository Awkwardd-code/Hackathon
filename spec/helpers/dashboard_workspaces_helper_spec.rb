require "rails_helper"

RSpec.describe DashboardWorkspacesHelper, type: :helper do
  describe "#dashboard_external_url" do
    it "allows absolute HTTP URLs without embedded credentials only" do
      expect(helper.dashboard_external_url("https://example.com/project")).to eq("https://example.com/project")
      expect(helper.dashboard_external_url("javascript:alert(1)")).to be_nil
      expect(helper.dashboard_external_url("https://name:secret@example.com")).to be_nil
      expect(helper.dashboard_external_url("not a URL")).to be_nil
    end
  end
end
