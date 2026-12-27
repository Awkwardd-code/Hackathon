require "net/smtp"
require "socket"
require "timeout"

class NotificationDeliveryJob < ApplicationJob
  retry_on Net::SMTPError, IOError, SocketError, SystemCallError, Timeout::Error, wait: 5.minutes, attempts: 3

  def perform(notification_id)
    notification = Notification.find(notification_id)
    notification.update!(delivery_status: "queued")
    NotificationMailer.notification(notification:).deliver_now
    notification.update!(delivery_status: "sent")
  rescue Net::SMTPError, IOError, SocketError, SystemCallError, Timeout::Error => error
    notification.update!(delivery_status: "failed")
    Rails.logger.error("Notification email delivery failed (#{error.class})")
    raise
  end
end
