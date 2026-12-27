require "net/smtp"
require "socket"
require "timeout"

class OrganizationInvitationDeliveryJob < ApplicationJob
  retry_on Net::SMTPError, IOError, SocketError, SystemCallError, Timeout::Error, wait: 5.minutes, attempts: 3

  def perform(invitation_id, token)
    invitation = OrganizationInvitation.find(invitation_id)
    invitation.update!(delivery_status: "queued")
    OrganizationMailer.invitation(invitation:, token:).deliver_now
    invitation.update!(delivery_status: "sent")
  rescue Net::SMTPError, IOError, SocketError, SystemCallError, Timeout::Error => error
    invitation.update!(delivery_status: "failed")
    Rails.logger.error("Organization invitation delivery failed (#{error.class})")
    raise
  end
end
