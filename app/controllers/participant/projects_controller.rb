module Participant
  class ProjectsController < ApplicationController
    layout "participant/dashboard"

    before_action :load_project, only: %i[show edit update destroy]

    def index
      @projects = visible_projects.order_by(updated_at: :desc).to_a
    end

    def new
      @project = Project.new
      @registrations = Registration.where(user_id: current_user.id, status: "confirmed").order_by(created_at: :desc).to_a
      @hackathons = @registrations.map(&:hackathon).compact.uniq(&:id)
      @teams = active_teams
      @selected_hackathon_id = params[:hackathon_id]
    end

    def create
      hackathon = Hackathon.publicly_visible.where(id: params.dig(:project, :hackathon_id)).first
      return head :not_found unless hackathon

      team = selected_team(hackathon)
      return redirect_to(new_participant_project_path, alert: "Select a team you belong to.") if params.dig(:project, :team_id).present? && !team

      result = ProjectService.create(
        user: current_user,
        hackathon:,
        team:,
        attributes: project_params
      )
      unless result.success?
        @project = Project.new(project_params.except(:hackathon_id, :team_id, :cover_media_id, :image_media_ids, :document_media_ids))
        @registrations = Registration.where(user_id: current_user.id, status: "confirmed").to_a
        @hackathons = @registrations.map(&:hackathon).compact.uniq(&:id)
        @teams = active_teams
        @selected_hackathon_id = hackathon.id.to_s
        @project_errors = result.errors
        return render :new, status: :unprocessable_content
      end

      redirect_to participant_project_path(result.project), notice: "Project draft created."
    end

    def show
      @latest_submission = @project.submissions.order_by(version: :desc).first
      @cover_asset = media_asset(@project.cover_media_id)
      @image_assets = media_assets(@project.image_media_ids)
      @document_assets = media_assets(@project.document_media_ids)
      @can_submit = can_submit_project?
    end

    def edit
      @cover_asset = media_asset(@project.cover_media_id)
      @image_assets = media_assets(@project.image_media_ids)
      @document_assets = media_assets(@project.document_media_ids)
    end

    def update
      result = ProjectService.update(user: current_user, project: @project, attributes: project_params)
      return render_edit_error(result.errors) unless result.success?

      redirect_to participant_project_path(@project), notice: "Project draft saved."
    end

    def destroy
      result = ProjectService.destroy(user: current_user, project: @project)
      return redirect_to(participant_project_path(@project), alert: result.errors.to_sentence) unless result.success?

      redirect_to participant_projects_path, notice: "Project deleted."
    end

    private

    def visible_projects
      team_ids = active_teams.map(&:id)
      Project.any_of(
        { owner_id: current_user.id, team_id: nil },
        { :team_id.in => team_ids }
      )
    end

    def load_project
      return head :not_found unless BSON::ObjectId.legal?(params[:id])

      @project = visible_projects.where(id: params[:id]).first
      head :not_found unless @project
    end

    def active_teams
      member_ids = TeamMember.where(user_id: current_user.id, status: "active").pluck(:team_id)
      return [] if member_ids.empty?

      Team.where(:id.in => member_ids, status: "active").to_a
    end

    def selected_team(hackathon)
      team_id = params.dig(:project, :team_id)
      return if team_id.blank? || !BSON::ObjectId.legal?(team_id.to_s)

      active_teams.find { |team| team.id.to_s == team_id.to_s && team.hackathon_id == hackathon.id }
    end

    def can_submit_project?
      @project.team_id ? @project.team&.leader_id == current_user.id : @project.owner_id == current_user.id
    end

    def media_asset(id)
      return unless id

      MediaAsset.where(id: id).first
    end

    def media_assets(ids)
      return [] if ids.blank?

      MediaAsset.where(:id.in => ids).to_a
    end

    def project_params
      params.require(:project).permit(
        :hackathon_id, :team_id, :title, :short_description, :description, :problem_statement,
        :proposed_solution, :innovation, :technical_implementation, :target_audience, :expected_impact,
        :repository_url, :demo_url, :presentation_url, :video_url, :cover_media_id,
        technology_stack: [], image_media_ids: [], document_media_ids: []
      )
    end

    def render_edit_error(errors)
      @cover_asset = media_asset(@project.cover_media_id)
      @image_assets = media_assets(@project.image_media_ids)
      @document_assets = media_assets(@project.document_media_ids)
      flash.now[:alert] = errors.to_sentence
      render :edit, status: :unprocessable_content
    end
  end
end
