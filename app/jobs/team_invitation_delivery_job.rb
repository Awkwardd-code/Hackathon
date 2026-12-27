require "net/smtp"
require "socket"
require "timeout"

class TeamInvitationDeliveryJob < ApplicationJob
  retry_on Net::SMTPError, IOError, SocketError, SystemCallError, Timeout::Error, wait: 5.minutes, attempts: 3

  def perform(invitation_id, token)
    invitation = TeamInvitation.find(invitation_id)
    invitation.update!(delivery_status: "queued")
    TeamInvitationMailer.invitation(invitation:, token:).deliver_now
    invitation.update!(delivery_status: "sent")
  rescue Net::SMTPError, IOError, SocketError, SystemCallError, Timeout::Error => error
    invitation.update!(delivery_status: "failed")
    Rails.logger.error("Team invitation delivery failed (#{error.class})")
    raise
  end
end
