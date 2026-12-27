class OrganizationMailer < ApplicationMailer
  def invitation(invitation:, token:)
    @invitation = invitation
    @organization = invitation.organization
    @accept_url = "#{Authentication::Configuration.base_url}/organization/invitations/#{token}/accept"
    mail(to: invitation.email, subject: "You're invited to #{@organization.name} on NEXORA") do |format|
      format.text { render plain: "You have been invited to join #{@organization.name} on NEXORA.\n\nAccept the invitation: #{@accept_url}\n\nThis invitation expires in seven days." }
    end
  end
end
