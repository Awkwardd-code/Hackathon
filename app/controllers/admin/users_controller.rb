module Admin
  class UsersController < BaseController
    PAGE_SIZE = 25

    def index
      @role_filter = params[:role_filter].presence_in(User::ROLES)
      @status_filter = params[:status].presence_in(User::ACCOUNT_STATUSES)
      @verification_filter = %w[verified unverified].include?(params[:verification]) ? params[:verification] : nil
      @registration_filter = %w[30d 365d].include?(params[:registered]) ? params[:registered] : nil
      @activity_filter = %w[active_30d inactive_30d].include?(params[:activity]) ? params[:activity] : nil
      @query = params[:q].to_s.strip[0, 100]
      criteria = User.all
      criteria = criteria.where(role: @role_filter) if @role_filter
      criteria = criteria.where(account_status: @status_filter) if @status_filter
      criteria = criteria.where(email_verified: @verification_filter == "verified") if @verification_filter
      registration_start = @registration_filter == "30d" ? 30.days.ago : 365.days.ago
      criteria = criteria.where(:created_at.gte => registration_start) if @registration_filter
      if @activity_filter == "active_30d"
        criteria = criteria.where(:last_login_at.gte => 30.days.ago)
      elsif @activity_filter == "inactive_30d"
        criteria = criteria.any_of({ last_login_at: nil }, { :last_login_at.lt => 30.days.ago })
      end
      if @query.present?
        expression = Regexp.new(Regexp.escape(@query), Regexp::IGNORECASE)
        criteria = criteria.any_of({ full_name: expression }, { email: expression }, { username: expression })
      end

      @total_count = criteria.count
      @page = normalized_page(params[:page])
      @total_pages = [ (@total_count.to_f / PAGE_SIZE).ceil, 1 ].max
      @page = [ @page, @total_pages ].min
      @users = criteria.order_by(created_at: :desc).skip((@page - 1) * PAGE_SIZE).limit(PAGE_SIZE).to_a
      @filter_params = {
        role_filter: @role_filter,
        status: @status_filter,
        verification: @verification_filter,
        registered: @registration_filter,
        activity: @activity_filter,
        q: @query
      }.compact
      @account_counts = {
        total: User.count,
        active: User.where(account_status: "active").count,
        pending: User.where(account_status: "pending_verification").count,
        suspended: User.where(account_status: "suspended").count,
        deactivated: User.where(account_status: "deactivated").count
      }
      @page_title = if @role_filter == "participant"
        "Participant Directory"
      elsif @role_filter == "administrator"
        "Administrator Directory"
      else
        "User Management"
      end
      @page_description = "Review account records and access states. Sensitive credentials are not displayed."
      @active_page = @role_filter || "users"
    end

    def show
      @user = User.find(params[:id])
      @page_title = @user.full_name.presence || @user.email
      @page_description = "Administrative account overview. Authentication secrets and password data are never displayed."
      @active_page = "users"
      @role_options = User::ROLES
      @status_options = Authentication::AccountStatusService::TRANSITIONS.fetch(@user.account_status, [])
      @can_change_role = current_user.id != @user.id
      @authentication_events = (
        AuthenticationAuditLog.where(target_user_id: @user.id).order_by(created_at: :desc).limit(10).to_a +
        AuthenticationAuditLog.where(actor_user_id: @user.id).order_by(created_at: :desc).limit(10).to_a
      ).uniq(&:id).sort_by { |event| event.created_at || Time.at(0) }.reverse.first(15)
      @user_sessions = AuthenticationSession.where(user_id: @user.id).order_by(created_at: :desc).limit(10).to_a
      @user_notifications = Notification.where(user_id: @user.id).order_by(created_at: :desc).limit(20).to_a
      team_ids = TeamMember.where(user_id: @user.id).pluck(:team_id)
      @user_teams = Team.where(:id.in => team_ids).order_by(created_at: :desc).limit(10).to_a
      @user_submissions = Submission.where(:team_id.in => team_ids).order_by(created_at: :desc).limit(10).to_a
      @user_registrations = Registration.where(user_id: @user.id).order_by(created_at: :desc).limit(10).to_a
      @organization_records = Organization.where(owner_id: @user.id).order_by(created_at: :desc).limit(10).to_a
      @judge_records = Judge.where(user_id: @user.id).order_by(created_at: :desc).limit(10).to_a
    end

    def update_role
      user = User.find(params[:id])
      result = Authentication::RoleAssignmentService.assign(
        actor: current_user,
        user: user,
        role: params[:role],
        reason: params[:reason],
        ip_address: request.remote_ip
      )
      if result.success?
        redirect_to admin_user_path(user), notice: "The account role was updated."
      else
        redirect_to admin_user_path(user), alert: action_error(result.code)
      end
    end

    def update_status
      user = User.find(params[:id])
      result = Authentication::AccountStatusService.transition(
        actor: current_user,
        user: user,
        status: params[:account_status],
        reason: params[:reason],
        ip_address: request.remote_ip
      )
      if result.success?
        redirect_to admin_user_path(user), notice: "The account status was updated."
      else
        redirect_to admin_user_path(user), alert: action_error(result.code)
      end
    end

    private

    def normalized_page(value)
      number = Integer(value, 10)
      [ number, 1 ].max
    rescue ArgumentError, TypeError
      1
    end

    def action_error(code)
      return "A reason is required for this administrative change." if code == :reason_required
      return "You cannot change your own account role or status." if code == :self_change
      return "The requested status transition is not allowed." if code == :invalid_transition

      "The administrative change was rejected."
    end
  end
end
