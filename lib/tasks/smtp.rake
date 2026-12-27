namespace :smtp do
  desc "Send a real SMTP verification message to TEST_EMAIL"
  task verify: :environment do
    recipient = ENV["TEST_EMAIL"].to_s.strip
    unless recipient.match?(/\A[^@\s]+@[^@\s]+\.[^@\s]+\z/)
      abort "Set TEST_EMAIL to an explicit, valid recipient address."
    end
    unless Authentication::Configuration.smtp_configured?
      abort "SMTP is not configured; set SMTP_ADDRESS, SMTP_PORT, and MAILER_FROM_ADDRESS."
    end

    ActionMailer::Base.mail(
      to: recipient,
      from: ENV.fetch("MAILER_FROM_ADDRESS"),
      subject: "NEXORA SMTP verification",
      body: "This message confirms that the configured NEXORA SMTP server accepted a test delivery."
    ).deliver_now
    puts "SMTP server accepted the test message for the explicitly supplied recipient."
  rescue Net::SMTPError, SocketError, Timeout::Error, IOError, SystemCallError => error
    Rails.logger.error("SMTP verification failed (#{error.class})")
    abort "SMTP delivery failed (#{error.class}); no credentials or message content were logged."
  end
end
