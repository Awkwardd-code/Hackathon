require "rails_helper"

RSpec.describe Participant::WorkspaceHelper, type: :helper do
  describe "#participant_external_url" do
    it "allows only absolute HTTP and HTTPS URLs without embedded credentials" do
      expect(helper.participant_external_url("https://github.com/nexora/project")).to eq("https://github.com/nexora/project")
      expect(helper.participant_external_url("http://example.com/demo")).to eq("http://example.com/demo")
      expect(helper.participant_external_url("javascript:alert(1)")).to be_nil
      expect(helper.participant_external_url("https://user:password@example.com")).to be_nil
      expect(helper.participant_external_url("not a URL")).to be_nil
    end
  end
end
