module Participant
  class SubmissionsController < ApplicationController
    layout "participant/dashboard"

    before_action :set_submission, only: %i[show resubmit withdraw]

    def index
      redirect_to dashboard_submissions_path
    end

    def show
      @file_assets = MediaAsset.where(:id.in => @submission.file_media_ids).to_a
      @can_withdraw = %w[submitted resubmitted revision_requested].include?(@submission.status)
    end

    def create
      project = visible_projects.where(id: params[:project_id]).first
      return head :not_found unless project

      result = SubmissionService.submit(user: current_user, project:)
      return redirect_to(participant_project_path(project), alert: result.errors.to_sentence) unless result.success?

      redirect_to participant_submission_path(result.submission), notice: "Project submitted as version #{result.submission.version}."
    end

    def resubmit
      result = SubmissionService.resubmit(user: current_user, project: @submission.project)
      return redirect_to(participant_submission_path(@submission), alert: result.errors.to_sentence) unless result.success?

      redirect_to participant_submission_path(result.submission), notice: "Project resubmitted as version #{result.submission.version}."
    end

    def withdraw
      result = SubmissionService.withdraw(user: current_user, submission: @submission)
      return redirect_to(participant_submission_path(@submission), alert: result.errors.to_sentence) unless result.success?

      redirect_to participant_submission_path(@submission), notice: "Submission withdrawn."
    end

    private

    def set_submission
      return head :not_found unless BSON::ObjectId.legal?(params[:id])

      @submission = visible_submissions.where(id: params[:id]).first
      head :not_found unless @submission
    end

    def visible_projects
      team_ids = TeamMember.where(user_id: current_user.id, status: "active").pluck(:team_id)
      Project.any_of({ owner_id: current_user.id, team_id: nil }, { :team_id.in => team_ids })
    end

    def visible_submissions
      team_ids = TeamMember.where(user_id: current_user.id, status: "active").pluck(:team_id)
      Submission.any_of({ participant_id: current_user.id, team_id: nil }, { :team_id.in => team_ids })
    end
  end
end
