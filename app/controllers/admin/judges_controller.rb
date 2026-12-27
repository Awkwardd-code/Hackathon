module Admin
  class JudgesController < BaseController
    def index
      @page_title = "Judge Management"
      @page_description = "Review judge accounts and existing judge-to-hackathon associations."
      @active_page = "judges"
      @query = params[:q].to_s.strip[0, 100]
      @status_filter = User::ACCOUNT_STATUSES.include?(params[:status]) ? params[:status] : nil
      criteria = User.where(role: "judge")
      criteria = criteria.where(account_status: @status_filter) if @status_filter
      if @query.present?
        expression = Regexp.new(Regexp.escape(@query), Regexp::IGNORECASE)
        criteria = criteria.any_of({ full_name: expression }, { email: expression }, { username: expression })
      end
      @judges = criteria.order_by(created_at: :desc).limit(100).to_a
      assignments = Judge.where(:user_id.in => @judges.map(&:id)).to_a
      @assignments_by_user = assignments.group_by { |assignment| assignment.user_id.to_s }
      @judge_count = User.where(role: "judge").count
      @unverified_judge_count = User.where(role: "judge", email_verified: false).count
    end

    def show
      @judge_user = User.where(id: params[:id], role: "judge").first
      return head :not_found unless @judge_user

      @page_title = @judge_user.full_name.presence || @judge_user.email
      @page_description = "Judge account details and current event associations. Applications and review queues are not modeled."
      @active_page = "judges"
      @judge_assignments = Judge.where(user_id: @judge_user.id).order_by(created_at: :desc).limit(50).to_a
      @evaluation_count = Evaluation.where(:judge_id.in => @judge_assignments.map(&:id)).count
    end
  end
end
