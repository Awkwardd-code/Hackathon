require "rails_helper"

RSpec.describe "Authentication pages", type: :request do
  let(:modern_browser) do
    "Mozilla/5.0 Chrome/131.0.0.0 Safari/537.36"
  end

  {
    "/login" => "Welcome back!",
    "/register" => "build something amazing.",
    "/register/account-type" => "How will you use NEXORA?",
    "/forgot-password" => "Forgot your password?"
  }.each do |path, expected_content|
    it "renders #{path} in the authentication layout" do
      get path, headers: { "User-Agent" => modern_browser }

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(expected_content)
      expect(response.body).to include('class="authentication-page"')
      expect(response.body).not_to include('aria-label="Main navigation"')
    end
  end

  it "requires a registration session, a reset token, and completed verification for protected flow pages" do
    get "/verify-email", headers: { "User-Agent" => modern_browser }
    expect(response).to redirect_to(register_path)

    get "/reset-password", headers: { "User-Agent" => modern_browser }
    expect(response).to redirect_to(forgot_password_path)

    get "/register/success", headers: { "User-Agent" => modern_browser }
    expect(response).to redirect_to(register_path)
  end

  it "renders real POST forms rather than preview forms" do
    get "/login", headers: { "User-Agent" => modern_browser }

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('action="/login"')
    expect(response.body).to include('name="email"')
    expect(response.body).to include('name="password"')

    get "/register", params: { account_type: "participant" }, headers: { "User-Agent" => modern_browser }

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('action="/register"')
    expect(response.body).to include('name="password_confirmation"')
  end

  it "submits Google OAuth outside Turbo so the provider redirect is a full-page navigation" do
    allow(Rails.application.config.x).to receive(:google_oauth_enabled).and_return(true)

    get "/login", headers: { "User-Agent" => modern_browser }

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('action="/auth/google_oauth2"')
    expect(response.body).to include('data-turbo="false"')
  end

  it "rejects an invalid registration before trying to create an account" do
    post register_path, params: {
      full_name: "NEXORA Member",
      email: "member@example.com",
      account_type: "participant",
      password: "weak-pass",
      password_confirmation: "weak-pass",
      terms_accepted: "1"
    }, headers: { "User-Agent" => modern_browser }

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("Please check your details, password, and agreement to the terms.")
  end

  it "redirects unauthenticated users away from role-protected dashboards" do
    [ "/participant/dashboard", "/organization/dashboard", "/judge/dashboard", "/admin" ].each do |path|
      get path, headers: { "User-Agent" => modern_browser }

      expect(response).to redirect_to(login_path)
    end
  end

  it "renders the password reset form only when a reset token is valid" do
    allow(Authentication::PasswordResetService).to receive(:valid_token?).with("valid-reset-token").and_return(true)

    get "/reset-password", params: { token: "valid-reset-token" }, headers: { "User-Agent" => modern_browser }

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('action="/reset-password"')
    expect(response.body).to include('name="token"')
    expect(response.body).to include('value="valid-reset-token"')
  end

  it "signs out safely when no active session exists" do
    delete authentication_sign_out_path, headers: { "User-Agent" => modern_browser }

    expect(response).to redirect_to(root_path)
  end

  it "passes only recognized account types through to registration" do
    get "/register", params: { account_type: "organization" }, headers: { "User-Agent" => modern_browser }

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Selected path:")
    expect(response.body).to include("Organization")

    get "/register", params: { account_type: "administrator" }, headers: { "User-Agent" => modern_browser }

    expect(response).to have_http_status(:ok)
    expect(response.body).not_to include("Selected path:")
  end

  it "keeps the existing public homepage shell" do
    get "/", headers: { "User-Agent" => modern_browser }

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('class="site-header"')
    expect(response.body).to include('class="site-footer"')
    expect(response.body).not_to include('class="authentication-page"')
  end
end
