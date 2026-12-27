require "rails_helper"

RSpec.describe Authentication::Configuration do
  it "rejects a test MongoDB URI identical to the development URI" do
    development_uri = "mongodb://user:private@localhost:27017/nexora_test"
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:[]).with("MONGODB_URI").and_return(development_uri)
    allow(ENV).to receive(:[]).with("MONGODB_TEST_URI")
      .and_return("mongodb://another:secret@localhost:27017/nexora_test?authSource=other")

    expect { described_class.validate_test_database_isolated! }
      .to raise_error(ArgumentError, "MONGODB_TEST_URI must not point to the development database")
  end

  it "accepts separate test and development MongoDB databases" do
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:[]).with("MONGODB_URI").and_return("mongodb://localhost:27017/nexora_development")
    allow(ENV).to receive(:[]).with("MONGODB_TEST_URI").and_return("mongodb://localhost:27017/nexora_test")

    expect(described_class.validate_test_database_isolated!).to be(true)
  end

  it "requires an explicit test database name to end in test" do
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:[]).with("MONGODB_TEST_URI").and_return("mongodb://localhost:27017/nexora_production")

    expect { described_class.validate_test_database_isolated! }
      .to raise_error(ArgumentError, "MONGODB_TEST_URI must use a database name ending in test")
  end

  it "rejects localhost as the production MongoDB target" do
    allow(Rails).to receive(:env).and_return(ActiveSupport::StringInquirer.new("production"))
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:[]).with("MONGODB_URI").and_return("mongodb://localhost:27017/nexora_production")
    allow(ENV).to receive(:[]).with("APP_BASE_URL").and_return("https://nexora.example")

    expect { described_class.validate_production! }
      .to raise_error(ArgumentError, /non-local MongoDB database/)
  end

  it "reports production configuration errors without disclosing credentials" do
    allow(Rails).to receive(:env).and_return(ActiveSupport::StringInquirer.new("production"))
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:[]).with("MONGODB_URI").and_return(nil)
    allow(ENV).to receive(:[]).with("APP_BASE_URL").and_return(nil)
    allow(ENV).to receive(:[]).with("GOOGLE_CLIENT_ID").and_return("private-client-id")
    allow(ENV).to receive(:[]).with("GOOGLE_CLIENT_SECRET").and_return("private-client-secret")
    allow(ENV).to receive(:[]).with("GOOGLE_REDIRECT_URI").and_return(nil)

    expect { described_class.validate_production! }
      .to raise_error(ArgumentError) { |error|
        expect(error.message).to include("MONGODB_URI", "APP_BASE_URL", "Google OAuth")
        expect(error.message).not_to include("private-client")
      }
  end

  it "keeps Action Mailer on the in-memory adapter in test" do
    expect(ActionMailer::Base.delivery_method).to eq(:test)
  end
end
