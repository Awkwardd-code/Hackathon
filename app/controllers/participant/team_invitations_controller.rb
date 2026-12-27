module Participant
  class TeamInvitationsController < ApplicationController
    layout "participant/dashboard"

    before_action :set_invitation, only: %i[accept reject]

    def confirm
      @invitation = invitation_for_token
      head :not_found unless @invitation&.invitee_id == current_user.id && @invitation.valid_token?(params[:token])
    end

    def accept
      respond("accepted")
    end

    def reject
      respond("rejected")
    end

    def accept_token
      @invitation = invitation_for_token
      return head :not_found unless @invitation&.invitee_id == current_user.id && @invitation.valid_token?(params[:token])

      respond("accepted")
    end

    private

    def set_invitation
      @invitation = TeamInvitation.where(id: params[:id], invitee_id: current_user.id).first
      head :not_found unless @invitation
    end

    def invitation_for_token
      TeamInvitation.where(
        token_digest: Authentication::Cryptography.digest(params[:token].to_s)
      ).first
    end

    def respond(decision)
      result = decision == "accepted" ?
        TeamService.accept(user: current_user, invitation: @invitation) :
        TeamService.reject(user: current_user, invitation: @invitation)
      if result.success?
        redirect_to dashboard_teams_path, notice: decision == "accepted" ? "You joined #{@invitation.team.name}." : "Invitation declined."
      else
        redirect_to dashboard_teams_path, alert: result.errors.to_sentence
      end
    end
  end
end
