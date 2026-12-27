require Rails.root.join("app/services/authentication/configuration")

Authentication::Configuration.validate_production! if Rails.env.production?
Authentication::Configuration.validate_test_database_isolated! if Rails.env.test?

Rails.application.config.action_mailer.default_url_options = Authentication::Configuration.default_url_options

if Rails.env.test?
  Rails.application.config.action_mailer.delivery_method = :test
  Rails.application.config.action_mailer.raise_delivery_errors = true
elsif Authentication::Configuration.smtp_configured?
  Rails.application.config.action_mailer.delivery_method = :smtp
  Rails.application.config.action_mailer.smtp_settings = Authentication::Configuration.smtp_settings
  Rails.application.config.action_mailer.raise_delivery_errors = true
else
  Rails.application.config.action_mailer.delivery_method = :test
  Rails.application.config.action_mailer.raise_delivery_errors = false
end

Rails.application.config.x.google_oauth_enabled = Authentication::Configuration.google_oauth_configured?

if Rails.application.config.x.google_oauth_enabled
  Rails.application.config.middleware.use OmniAuth::Builder do
    provider :google_oauth2,
      ENV.fetch("GOOGLE_CLIENT_ID"),
      ENV.fetch("GOOGLE_CLIENT_SECRET"),
      scope: "email,profile",
      prompt: "select_account",
      redirect_uri: ENV.fetch("GOOGLE_REDIRECT_URI")
  end
end

OmniAuth.config.allowed_request_methods = [ :post ]
