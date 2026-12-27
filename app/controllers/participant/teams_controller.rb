module Participant
  class TeamsController < ApplicationController
    layout "participant/dashboard"

    before_action :set_team, only: %i[show edit update destroy invite cancel_invitation remove_member leave transfer_leadership]
    before_action :set_invitation, only: :cancel_invitation
    before_action :set_membership, only: %i[remove_member transfer_leadership]

    def index
      @memberships = TeamMember.where(user_id: current_user.id, status: "active").order_by(created_at: :desc).to_a
      @teams = Team.where(:id.in => @memberships.map(&:team_id)).where(status: "active").to_a
      team_ids = @teams.map(&:id)
      @team_members_by_team = team_ids.empty? ? {} : TeamMember.where(:team_id.in => team_ids, status: "active").to_a.group_by(&:team_id)
      @incoming_invitations = TeamInvitation.where(invitee_id: current_user.id, status: "pending")
        .where(:expires_at.gt => Time.current).order_by(created_at: :desc).to_a
      @outgoing_invitations = TeamInvitation.where(inviter_id: current_user.id, status: "pending")
        .where(:expires_at.gt => Time.current).order_by(created_at: :desc).to_a
    end

    def new
      @hackathons = Hackathon.publicly_visible.to_a.select do |hackathon|
        hackathon.participation_settings["mode"].in?(%w[teams teams_or_individuals]) &&
          hackathon.registration_opens_at && hackathon.registration_opens_at <= Time.current &&
          hackathon.registration_closes_at && hackathon.registration_closes_at >= Time.current
      end
    end

    def create
      hackathon = Hackathon.publicly_visible.where(id: params.dig(:team, :hackathon_id)).first
      return head :not_found unless hackathon

      result = TeamService.create(user: current_user, hackathon:, attributes: team_params)
      return redirect_to(participant_teams_path, alert: result.errors.to_sentence) unless result.success?

      redirect_to participant_team_path(result.record), notice: "Your team has been created."
    end

    def show
      @logo_asset = MediaAsset.where(id: @team.logo_media_id).first if @team.logo_media_id
      @memberships = TeamMember.where(team_id: @team.id, status: "active").order_by(created_at: :asc).to_a
      @invitations = TeamInvitation.where(team_id: @team.id).order_by(created_at: :desc).limit(50).to_a
      @activities = TeamActivity.where(team_id: @team.id).order_by(created_at: :desc).limit(20).to_a
      @project = Project.where(team_id: @team.id).first
      @latest_submission = @project&.submissions&.order_by(version: :desc)&.first
      @can_manage = @team.leader_id == current_user.id
    end

    def edit
      @logo_asset = MediaAsset.where(id: @team.logo_media_id).first if @team.logo_media_id
    end

    def update
      result = TeamService.update(user: current_user, team: @team, attributes: team_params)
      return redirect_to(participant_team_path(@team), alert: result.errors.to_sentence) unless result.success?

      redirect_to participant_team_path(@team), notice: "Team details updated."
    end

    def destroy
      result = TeamService.dissolve(user: current_user, team: @team)
      return redirect_to(participant_team_path(@team), alert: result.errors.to_sentence) unless result.success?

      redirect_to participant_teams_path, notice: "The empty team was closed."
    end

    def invite
      result = TeamService.invite(
        user: current_user,
        team: @team,
        participant_id: params.dig(:invitation, :participant_id),
        email: params.dig(:invitation, :email)
      )
      redirect_to participant_team_path(@team), result.success? ? { notice: "Invitation sent." } : { alert: result.errors.to_sentence }
    end

    def cancel_invitation
      result = TeamService.cancel_invitation(user: current_user, invitation: @invitation)
      redirect_to participant_team_path(@team), result.success? ? { notice: "Invitation cancelled." } : { alert: result.errors.to_sentence }
    end

    def remove_member
      result = TeamService.remove_member(user: current_user, team: @team, membership: @membership)
      redirect_to participant_team_path(@team), result.success? ? { notice: "Team member removed." } : { alert: result.errors.to_sentence }
    end

    def leave
      result = TeamService.leave(user: current_user, team: @team)
      destination = result.success? ? participant_teams_path : participant_team_path(@team)
      redirect_to destination, result.success? ? { notice: "You left the team." } : { alert: result.errors.to_sentence }
    end

    def transfer_leadership
      result = TeamService.transfer_leadership(user: current_user, team: @team, membership: @membership)
      redirect_to participant_team_path(@team), result.success? ? { notice: "Team leadership transferred." } : { alert: result.errors.to_sentence }
    end

    private

    def set_team
      unless BSON::ObjectId.legal?(params[:id] || params[:team_id])
        return head :not_found
      end

      team_id = params[:id] || params[:team_id]
      membership = TeamMember.where(team_id:, user_id: current_user.id, status: "active").first
      @team = membership&.team
      head :not_found unless @team&.status == "active"
    end

    def set_invitation
      return if performed?

      @invitation = TeamInvitation.where(id: params[:invitation_id], team_id: @team.id).first
      head :not_found unless @invitation
    end

    def set_membership
      return if performed?

      @membership = TeamMember.where(id: params[:member_id], team_id: @team.id, status: "active").first
      head :not_found unless @membership
    end

    def team_params
      params.require(:team).permit(:hackathon_id, :name, :description, :logo_media_id)
    end
  end
end
