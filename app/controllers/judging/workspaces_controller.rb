module Judging
  class WorkspacesController < ApplicationController
    layout "judge_dashboard"

    PAGES = {
      "overview" => [ "Judge overview", "A focused view of your review workload.", "WORKSPACE" ],
      "hackathons" => [ "My hackathons", "Competitions connected to your judge assignments.", "WORKSPACE" ],
      "submissions" => [ "Assigned submissions", "Review assignment records are not available yet.", "WORKSPACE" ],
      "submission_detail" => [ "Submission details", "Project information and the available review history.", "WORKSPACE" ],
      "review" => [ "Evaluation workspace", "Review criteria and scoring workflows.", "REVIEW" ],
      "flag" => [ "Flag a submission", "Report a concern for appropriate administrative attention.", "REVIEW" ],
      "completed_reviews" => [ "Saved evaluations", "Evaluation records linked to your account; a completion state is not stored.", "REVIEW" ],
      "revisions" => [ "Revision reviews", "Updated submission versions and their review history.", "REVIEW" ],
      "statistics" => [ "Review statistics", "Your review activity using available evaluation records.", "INSIGHTS" ],
      "history" => [ "Evaluation history", "Searchable history of evaluations attached to your account.", "INSIGHTS" ],
      "profile" => [ "My profile", "Manage your judge profile.", "PERSONAL" ],
      "availability" => [ "Expertise & availability", "Set preferences for future assignments.", "PERSONAL" ],
      "notifications" => [ "Notifications", "Judge notifications are not connected yet.", "PERSONAL" ],
      "settings" => [ "Account settings", "Manage account preferences and security.", "PERSONAL" ],
      "help" => [ "Help & support", "Guidance for fair and constructive evaluations.", "ACCOUNT" ]
    }.freeze

    def show
      @page_key = params[:page]
      @page = PAGES[@page_key]
      return head :not_found unless @page

      @judge_assignments = Judge.where(user_id: current_user.id).to_a
      judge_ids = @judge_assignments.map(&:id)
      hackathon_ids = @judge_assignments.map(&:hackathon_id)
      @evaluations = Evaluation.where(:judge_id.in => judge_ids).to_a.select do |evaluation|
        evaluation.submission && hackathon_ids.include?(evaluation.submission.hackathon_id)
      end
      @reviewed_submissions = @evaluations.map(&:submission).compact
      @hackathons = @judge_assignments.map(&:hackathon).compact.uniq(&:id)
      judge_ids = @judge_assignments.map(&:id)
      @allocations = SubmissionAllocation.where(:judge_id.in => judge_ids).to_a
      @assigned_submissions = @allocations.map(&:submission).compact.uniq(&:id)
      @stats = [
        [ "Assigned submissions", @assigned_submissions.length, "Submissions allocated to your approved judge assignments" ],
        [ "Pending reviews", "Not tracked", "Pending assignment workflow is not implemented" ],
        [ "Saved evaluations", @evaluations.length, "Saved evaluations linked to your judge account" ],
        [ "Flagged submissions", "Not connected", "Flag workflow is not implemented" ],
        [ "Revision reviews", "Not connected", "Revision history is not modeled yet" ],
        [ "Review progress", "Not available", "No assignment denominator is available" ]
      ]
      @records = case @page_key
      when "hackathons" then @hackathons
      when "completed_reviews", "history", "statistics" then @evaluations
      when "submissions" then @assigned_submissions
      else []
      end
      @workspace_kind = "judge"
      @workspace_navigation = navigation
      load_selected_submission if %w[submission_detail review flag].include?(@page_key)
    end

    def update_profile
      judge = Judge.where(user_id: current_user.id).first
      return head :not_found unless judge

      permitted = params.require(:judge).permit(
        :professional_title, :organization, :biography, :professional_experience,
        :technical_skills, :research_interests, :industry_experience, :education,
        :website, :linkedin, :portfolio, :contact_information
      ).to_h
      expertise = Array(params.dig(:judge, :areas_of_expertise)).flat_map { |value| value.to_s.split(",") }.map(&:strip).reject(&:blank?)
      profile = judge.profile.merge(permitted).merge("areas_of_expertise" => expertise)
      judge.profile = profile
      judge.profile_revision = judge.profile_revision.to_i + 1
      judge.profile_updated_at = Time.current
      if judge.save
        redirect_to "/judge/profile", notice: "Judge profile saved."
      else
        redirect_to "/judge/profile", alert: judge.errors.full_messages.to_sentence
      end
    end

    def update_availability
      judge = Judge.where(user_id: current_user.id).first
      return head :not_found unless judge

      judge.availability = params.dig(:judge, :availability).presence || "available"
      preferred_categories = Array(params.dig(:judge, :preferred_categories)).flat_map { |value| value.to_s.split(",") }.map(&:strip).reject(&:blank?)
      profile = judge.profile.merge(
        "preferred_categories" => preferred_categories,
        "availability_notes" => params.dig(:judge, :availability_notes),
        "maximum_workload" => params.dig(:judge, :maximum_workload)
      )
      judge.profile = profile
      if judge.save
        redirect_to "/judge/availability", notice: "Availability updated."
      else
        redirect_to "/judge/availability", alert: judge.errors.full_messages.to_sentence
      end
    end

    def logout
      revoke_current_authentication_session
      redirect_to login_path, notice: "You have been signed out."
    end

    private

    def load_selected_submission
      @submission = @assigned_submissions.find { |record| record.id.to_s == params[:id].to_s }
      @submission ||= @reviewed_submissions.find { |record| record.id.to_s == params[:id].to_s }
      head :not_found unless @submission
      return unless @submission

      approved_judge_ids = @judge_assignments.select { |assignment| assignment.status == "approved" }.map(&:id)
      @allocation = @allocations.find { |allocation| allocation.submission_id == @submission.id && approved_judge_ids.include?(allocation.judge_id) }
      @evaluation = Evaluation.where(
        judge_id: @allocation&.judge_id,
        submission_id: @submission.id
      ).first
    end

    def navigation
      [
        [ "WORKSPACE", [
          [ "Overview", "/judge/dashboard", "overview" ],
          [ "My hackathons", "/judge/hackathons", "hackathons" ],
          [ "Assigned submissions", "/judge/submissions", "submissions" ]
        ] ],
        [ "REVIEW", [
          [ "Pending reviews", "/judge/submissions?status=pending", "pending" ],
          [ "In progress", "/judge/submissions?status=in_progress", "in_progress" ],
          [ "Saved evaluations", "/judge/reviews/completed", "completed_reviews" ],
          [ "Flagged submissions", "/judge/submissions?status=flagged", "flagged" ],
          [ "Revision reviews", "/judge/revisions", "revisions" ]
        ] ],
        [ "INSIGHTS", [
          [ "Review statistics", "/judge/statistics", "statistics" ],
          [ "Evaluation history", "/judge/history", "history" ]
        ] ],
        [ "PERSONAL", [
          [ "My profile", "/judge/profile", "profile" ],
          [ "Expertise & availability", "/judge/availability", "availability" ],
          [ "Notifications", "/judge/notifications", "notifications" ],
          [ "Account settings", "/judge/settings", "settings" ],
          [ "Security", "/judge/settings#security", "settings" ]
        ] ],
        [ "ACCOUNT", [ [ "Help & support", "/judge/help", "help" ] ] ]
      ]
    end
  end
end
