module Participant
  class RegistrationsController < ApplicationController
    layout "participant/dashboard"

    before_action :set_hackathon, only: %i[new create]
    before_action :set_registration, only: %i[show destroy]

    def new
      @teams = teams_for_hackathon
      @participation_type = params[:participation_type].presence || default_participation_type
      @eligibility = HackathonEligibilityService.call(
        user: current_user,
        hackathon: @hackathon,
        participation_type: @participation_type,
        team: selected_team
      )
    end

    def create
      team = selected_team
      return redirect_to(participant_new_hackathon_registration_path(@hackathon.id), alert: "Select a valid team.") if params.dig(:registration, :team_id).present? && !team

      result = HackathonRegistrationService.call(
        user: current_user,
        hackathon: @hackathon,
        attributes: registration_params,
        team:
      )
      unless result.success?
        @teams = teams_for_hackathon
        @participation_type = registration_params[:participation_type]
        @eligibility = HackathonEligibilityService.call(
          user: current_user,
          hackathon: @hackathon,
          participation_type: @participation_type,
          team:
        )
        @registration_errors = result.errors
        return render :new, status: result.code == :capacity_reached ? :conflict : :unprocessable_content
      end

      destination = result.registration.status == "waitlisted" ? "waitlist" : "confirmed"
      redirect_to dashboard_registrations_path, notice: "Registration #{destination} for #{@hackathon.title}."
    end

    def show
      @hackathon = @registration.hackathon
    end

    def destroy
      result = HackathonRegistrationService.withdraw(registration: @registration, user: current_user)
      if result.success?
        redirect_to dashboard_registrations_path, notice: "Your registration was withdrawn."
      else
        redirect_to participant_registration_path(@registration), alert: result.errors.to_sentence
      end
    end

    private

    def set_hackathon
      @hackathon = Hackathon.publicly_visible.where(id: params[:hackathon_id]).first
      head :not_found unless @hackathon
    end

    def set_registration
      @registration = Registration.where(id: params[:id], user_id: current_user.id).first
      head :not_found unless @registration
    end

    def teams_for_hackathon
      memberships = TeamMember.where(user_id: current_user.id, hackathon_id: @hackathon.id, status: "active").to_a
      Team.where(:id.in => memberships.map(&:team_id)).where(status: "active").to_a
    end

    def selected_team
      team_id = params.dig(:registration, :team_id) || params[:team_id]
      return if team_id.blank? || !BSON::ObjectId.legal?(team_id.to_s)

      teams_for_hackathon.find { |team| team.id.to_s == team_id.to_s }
    end

    def default_participation_type
      @hackathon.participation_settings["mode"] == "teams" ? "team" : "individual"
    end

    def registration_params
      params.require(:registration).permit(
        :participation_type,
        :team_id,
        :terms_accepted,
        answers: {},
        document_media_ids: []
      )
    end
  end
end
