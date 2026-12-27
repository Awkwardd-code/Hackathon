module Organizations
  class InvitationsController < ApplicationController
    before_action :set_organization, except: %i[accept confirm]
    before_action :set_invitation, only: :destroy

    def create
      return head :forbidden unless @organization.can_manage?(current_user)
      allowed = Authentication::RateLimiter.allow?(
        key: "organization_invitation:#{@organization.id}:#{current_user.id}",
        limit: 10,
        window: 1.hour
      )
      return redirect_to "/organization/team-members", alert: "Too many invitations were sent. Try again later." unless allowed

      attributes = params.require(:invitation).permit(:email, :role)
      email = attributes[:email].to_s.strip.downcase
      role = attributes[:role].to_s
      unless (OrganizationMembership::ROLES - [ "admin" ]).include?(role)
        return redirect_to "/organization/team-members", alert: "Choose a permitted organization role."
      end
      if @organization.invitations.where(email: email, accepted_at: nil, revoked_at: nil).where(:expires_at.gt => Time.current).exists?
        return redirect_to "/organization/team-members", alert: "An active invitation already exists for that email."
      end

      invitation, token = OrganizationInvitation.issue!(
        organization: @organization,
        invited_by: current_user,
        email: email,
        role: role
      )
      OrganizationInvitationDeliveryJob.perform_later(invitation.id.to_s, token)
      redirect_to "/organization/team-members", notice: "Invitation sent to #{invitation.email}."
    rescue Mongoid::Errors::Validations => error
      redirect_to "/organization/team-members", alert: error.document.errors.full_messages.to_sentence
    end

    def destroy
      return head :forbidden unless @organization.can_manage?(current_user)
      return redirect_to "/organization/team-members", alert: "This invitation is no longer pending." if @invitation.accepted_at

      @invitation.update!(revoked_at: Time.current)
      redirect_to "/organization/team-members", notice: "Invitation revoked."
    end

    def accept
      invitation = invitation_from_token
      return head :not_found unless invitation&.valid_token?(params[:token])
      return head :forbidden unless invitation.accept!(user: current_user, raw_token: params[:token])

      NotificationService.notify(
        user: invitation.invited_by,
        type: "organization_invitation_accepted",
        title: "Organization invitation accepted",
        body: "#{current_user.full_name} joined #{invitation.organization.name}.",
        record: invitation,
        action_url: "/organization/team-members"
      )
      redirect_to "/organization/dashboard", notice: "You joined #{invitation.organization.name}."
    end

    def confirm
      @invitation = invitation_from_token
      head :not_found unless @invitation&.valid_token?(params[:token])
    end

    private

    def invitation_from_token
      OrganizationInvitation.where(
        token_digest: Authentication::Cryptography.digest(params[:token].to_s)
      ).first
    end

    def set_organization
      @organization = Organization.for_user(current_user).first
      head :not_found unless @organization
    end

    def set_invitation
      return if performed? || !@organization
      return head :not_found unless BSON::ObjectId.legal?(params[:id])

      @invitation = @organization.invitations.where(id: params[:id]).first
      head :not_found unless @invitation
    end
  end
end
