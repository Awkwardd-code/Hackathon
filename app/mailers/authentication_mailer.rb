class AuthenticationMailer < ApplicationMailer
  def verification_code(email:, code:)
    @verification_code = code
    mail(to: email, subject: "Verify your NEXORA email")
  end

  def password_reset(email:, token:)
    @reset_url = Rails.application.routes.url_helpers.reset_password_url(
      token: token,
      **Rails.application.config.action_mailer.default_url_options
    )
    mail(to: email, subject: "Reset your NEXORA password")
  end

  def password_changed(email:)
    mail(to: email, subject: "Your NEXORA password was changed")
  end

  def self.delivery_configured?
    Rails.env.test? || (Authentication::Configuration.smtp_configured? && Authentication::Configuration.base_url.present?)
  end
end
