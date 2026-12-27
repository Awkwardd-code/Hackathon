class TeamInvitationMailer < ApplicationMailer
  def invitation(invitation:, token:)
    @invitation = invitation
    @team = invitation.team
    @accept_url = "#{Authentication::Configuration.base_url}/participant/team-invitations/token/#{token}"
    mail(to: invitation.invitee.email, subject: "You're invited to join #{@team.name} on NEXORA") do |format|
      format.text do
        render plain: "You have been invited to join #{@team.name} for #{@invitation.hackathon.title}.\n\nReview and accept the invitation: #{@accept_url}\n\nThis invitation expires in seven days."
      end
    end
  end
end
