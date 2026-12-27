class ApplicationMailer < ActionMailer::Base
  default from: -> { ENV.fetch("MAILER_FROM_ADDRESS", "noreply@nexora.example") }
  layout "mailer"
end
