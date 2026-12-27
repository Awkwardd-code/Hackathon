module Participant
  class WorkspaceController < ApplicationController
    layout "participant/dashboard"

    HACKATHON_STATUSES = %w[upcoming registration_open ongoing submission_open completed].freeze
    PAGE_SIZE = 12

    before_action :set_unread_notifications_count

    def show
      @page_title = "Overview"
      memberships = memberships_for_user
      @teams = teams_for(memberships)
      @registrations = Registration.where(user_id: current_user.id).to_a
      team_ids = @teams.map(&:id)
      @submissions = submissions_for(team_ids).order_by(updated_at: :desc).limit(4).to_a
      @projects = projects_for(team_ids).order_by(updated_at: :desc).limit(4).to_a
      @invitations = TeamInvitation.where(invitee_id: current_user.id, status: "pending")
        .where(:expires_at.gt => Time.current).order_by(created_at: :desc).limit(5).to_a
      @upcoming_hackathons = Hackathon.publicly_visible.where(:status.in => %w[published open soon ongoing active])
        .where(:starts_at.gte => Time.current)
        .order_by(starts_at: :asc)
        .limit(3)
        .to_a
      @all_activities = activity_records(memberships, team_ids)
      @recent_activities = @all_activities.first(5)
      @weekly_activity = (6.days.ago.to_date..Date.current).map do |date|
        @all_activities.count { |entry| entry.created_at&.to_date == date }
      end
      @learning_skills = learning_skills.first(3)
      @profile_completion = profile_completion
      @statistics = [
        { label: "Hackathons joined", value: @registrations.length, note: "Based on saved registrations", tone: "violet" },
        { label: "Active teams", value: @teams.length, note: "Based on your team memberships", tone: "blue" },
        { label: "Projects created", value: projects_for(team_ids).count, note: "Based on saved project records", tone: "coral" },
        { label: "Submissions completed", value: submissions_for(team_ids).where(:status.in => %w[submitted under_review resubmitted accepted_for_evaluation]).count, note: "Across your projects and teams", tone: "green" },
        { label: "Achievements earned", value: nil, note: "Achievement tracking is not available yet", tone: "pink" },
        { label: "NEXORA points", value: nil, note: "Points are not tracked yet", tone: "orange" }
      ]
    end

    def hackathons
      @page_title = "Explore hackathons"
      @filters = {
        query: params[:q].to_s.strip.first(100),
        mode: %w[online in-person hybrid].include?(params[:mode]) ? params[:mode] : "",
        status: HACKATHON_STATUSES.include?(params[:status]) ? params[:status] : "",
        category: params[:category].to_s.strip.first(80),
        location: params[:location].to_s.strip.first(100),
        eligible: params[:eligible] == "1",
        sort: %w[starts_at_asc starts_at_desc title_asc].include?(params[:sort]) ? params[:sort] : "starts_at_asc"
      }
      @invalid_date_filter = %i[from to].any? { |key| params[key].present? && parsed_date(params[key]).nil? }
      @invalid_page = params[:page].present? && !params[:page].to_s.match?(/\A\d+\z/)

      criteria = Hackathon.publicly_visible
      if @filters[:query].present?
        expression = /#{Regexp.escape(@filters[:query])}/i
        criteria = criteria.any_of({ title: expression }, { description: expression }, { category: expression })
      end
      criteria = criteria.where(mode: @filters[:mode]) if @filters[:mode].present?
      criteria = criteria.where(category: @filters[:category]) if @filters[:category].present?
      if @filters[:location].present?
        expression = /#{Regexp.escape(@filters[:location])}/i
        criteria = criteria.any_of({ city: expression }, { country: expression })
      end
      criteria = filter_by_event_status(criteria, @filters[:status]) if @filters[:status].present?
      criteria = criteria.where(:starts_at.gte => parsed_date(params[:from])) if parsed_date(params[:from])
      criteria = criteria.where(:starts_at.lte => parsed_date(params[:to]).end_of_day) if parsed_date(params[:to])

      if @filters[:eligible]
        records = criteria.order_by(hackathon_sort).to_a.select { |record| eligible_for_registration?(record) }
        @total_count = records.length
        @page = [ params[:page].to_s.to_i, 1 ].max
        @total_pages = [ (@total_count.to_f / PAGE_SIZE).ceil, 1 ].max
        @page = [ @page, @total_pages ].min
        @hackathons = records.slice((@page - 1) * PAGE_SIZE, PAGE_SIZE) || []
      else
        @total_count = criteria.count
        @page = [ params[:page].to_s.to_i, 1 ].max
        @total_pages = [ (@total_count.to_f / PAGE_SIZE).ceil, 1 ].max
        @page = [ @page, @total_pages ].min
        @hackathons = criteria.order_by(hackathon_sort).skip((@page - 1) * PAGE_SIZE).limit(PAGE_SIZE).to_a
      end
      @featured_hackathons = @hackathons.select(&:featured?)
      @categories = Hackathon.publicly_visible.distinct(:category).compact.sort
    end

    def hackathon
      @page_title = "Hackathon details"
      @hackathon = Hackathon.publicly_visible.where(id: params[:id]).first
      return head :not_found unless @hackathon

      @organization = @hackathon.organization
      @team_count = Team.where(hackathon_id: @hackathon.id).count
    end

    def registrations
      @page_title = "My registrations"
      @registrations = Registration.where(user_id: current_user.id).order_by(created_at: :desc).to_a
    end

    def teams
      @page_title = "My teams"
      @memberships = memberships_for_user
      @teams = teams_for(@memberships)
      @team_members_by_team = team_member_records(@teams)
      @incoming_invitations = TeamInvitation.where(invitee_id: current_user.id, status: "pending")
        .where(:expires_at.gt => Time.current).order_by(created_at: :desc).to_a
      @outgoing_invitations = TeamInvitation.where(inviter_id: current_user.id, status: "pending")
        .where(:expires_at.gt => Time.current).order_by(created_at: :desc).to_a
    end

    def projects
      @page_title = "My projects"
      @teams = teams_for(memberships_for_user)
      @team_members_by_team = team_member_records(@teams)
      @projects = projects_for(@teams.map(&:id)).order_by(updated_at: :desc).to_a
    end

    def submissions
      @page_title = "Submissions"
      @teams = teams_for(memberships_for_user)
      @submissions = submissions_for(@teams.map(&:id)).order_by(updated_at: :desc).to_a
    end

    def learning
      @page_title = "Learning & skills"
      @learning_skills = learning_skills
      @portfolio = @learning_skills.find { |skill| skill[:slug] == "portfolio" }
    end

    def achievements
      @page_title = "Achievements"
    end

    def careers
      @page_title = "Careers"
      @demo_job = Public::CareersController::DEMO_JOB
    end

    def bounties
      @page_title = "Bounties"
    end

    def notifications
      @page_title = "Notifications"
      @notifications = Notification.where(user_id: current_user.id).order_by(created_at: :desc).limit(100).to_a
    end

    def mark_notification_read
      notification = Notification.where(id: params[:id], user_id: current_user.id).first
      return redirect_to dashboard_notifications_path, alert: "That notification could not be found." unless notification

      notification.update!(read: true)
      redirect_to dashboard_notifications_path, notice: "Notification marked as read."
    end

    def mark_all_notifications_read
      Notification.where(user_id: current_user.id, read: false).update_all(read: true)
      redirect_to dashboard_notifications_path, notice: "All notifications marked as read."
    end

    def destroy_notification
      notification = Notification.where(id: params[:id], user_id: current_user.id).first
      return redirect_to dashboard_notifications_path, alert: "That notification could not be found." unless notification

      notification.destroy!
      redirect_to dashboard_notifications_path, notice: "Notification deleted."
    end

    def profile
      @page_title = "My profile"
      @user = current_user
      @profile_completion = profile_completion
    end

    def update_profile
      @user = current_user
      media_id = profile_params[:profile_media_id].to_s
      if media_id.present?
        @profile_media = if BSON::ObjectId.legal?(media_id)
          MediaAsset.where(id: media_id, user_id: current_user.id, purpose: "profile_image").first
        end
        if @profile_media
          @user.profile_image = @profile_media.secure_url
          @user.profile_media_id = @profile_media.id
        else
          @user.errors.add(:profile_image, "must be an image uploaded to your account")
        end
      end
      @user.username = profile_params[:username].to_s.strip.downcase if profile_params.key?(:username)
      if @user.username.present? && !@user.username.match?(/\A[a-z0-9_]{3,40}\z/)
        @user.errors.add(:username, "must be 3-40 letters, numbers, or underscores")
      end
      @user.assign_attributes(profile_params.except(:username, :profile_media_id))
      if @user.errors.empty? && @user.save
        redirect_to dashboard_profile_path, notice: "Your profile has been updated."
      else
        @page_title = "My profile"
        @profile_completion = profile_completion
        flash.now[:alert] = @user.errors.full_messages.to_sentence.presence || "Please review your profile details."
        render :profile, status: :unprocessable_content
      end
    end

    def settings
      @page_title = "Account settings"
    end

    def update_settings
      preferences = settings_params[:notification_preferences]&.to_h || {}
      attributes = {
        preferred_language: settings_params[:preferred_language],
        timezone: settings_params[:timezone],
        notification_preferences: preferences.slice("email", "product_updates", "event_reminders")
          .transform_values { |value| ActiveModel::Type::Boolean.new.cast(value) }
      }
      unless %w[en].include?(attributes[:preferred_language]) &&
          ActiveSupport::TimeZone[attributes[:timezone]].present?
        flash.now[:alert] = "Choose a supported language and timezone."
        @page_title = "Account settings"
        render :settings, status: :unprocessable_content
        return
      end

      current_user.update!(attributes)
      redirect_to dashboard_settings_path, notice: "Your preferences have been saved."
    end

    def security
      @page_title = "Security"
      @sessions = current_user.authentication_sessions
        .where(revoked_at: nil)
        .where(:expires_at.gt => Time.current)
        .order_by(last_activity_at: :desc)
        .to_a
      @google_connected = OAuthIdentity.where(user_id: current_user.id, provider: "google_oauth2").exists?
    end

    def destroy_session
      authentication_session = current_user.authentication_sessions.where(id: params[:id], revoked_at: nil).first
      return redirect_to dashboard_security_path, alert: "That session could not be found." unless authentication_session

      if session[:authentication_session_id].to_s == authentication_session.id.to_s
        Authentication::SessionService.revoke(authentication_session, ip_address: request.remote_ip)
        revoke_remember_cookie
        reset_session
        redirect_to login_path, notice: "This device has been signed out."
      else
        Authentication::SessionService.revoke(authentication_session, ip_address: request.remote_ip)
        redirect_to dashboard_security_path, notice: "The selected session has been signed out."
      end
    end

    def destroy_other_sessions
      Authentication::SessionService.revoke_all(user: current_user, ip_address: request.remote_ip)
      revoke_remember_cookie
      reset_session
      redirect_to login_path, notice: "All devices have been signed out. Please sign in again."
    end

    def activity
      @page_title = "Activity history"
      memberships = memberships_for_user
      team_ids = teams_for(memberships).map(&:id)
      entries = AuthenticationAuditLog.where(target_user_id: current_user.id).to_a
      entries += ParticipantActivity.where(user_id: current_user.id).to_a
      entries += TeamActivity.where(:team_id.in => team_ids).to_a
      entries += memberships
      entries += submissions_for(team_ids).to_a
      @activities = entries.sort_by { |entry| entry.created_at || Time.at(0) }.reverse.first(50)
    end

    private

    def set_unread_notifications_count
      @unread_notifications_count = Notification.where(user_id: current_user.id, read: false).count
    end

    def memberships_for_user
      TeamMember.where(user_id: current_user.id, status: "active").to_a
    end

    def teams_for(memberships)
      ids = memberships.map(&:team_id).compact.uniq
      ids.empty? ? [] : Team.where(:id.in => ids).to_a
    end

    def team_member_records(teams)
      ids = teams.map(&:id)
      ids.empty? ? {} : TeamMember.where(:team_id.in => ids, status: "active").to_a.group_by(&:team_id)
    end

    def submissions_for(team_ids)
      Submission.any_of(
        { participant_id: current_user.id, team_id: nil },
        { :team_id.in => team_ids }
      )
    end

    def projects_for(team_ids)
      Project.any_of(
        { owner_id: current_user.id, team_id: nil },
        { :team_id.in => team_ids }
      )
    end

    def eligible_for_registration?(hackathon)
      type = hackathon.participation_settings["mode"] == "teams" ? "team" : "individual"
      team = if type == "team"
        membership = TeamMember.where(hackathon_id: hackathon.id, user_id: current_user.id, status: "active").first
        membership&.team
      end
      HackathonEligibilityService.call(
        user: current_user,
        hackathon:,
        participation_type: type,
        team:,
        team_setup: type == "team" && team.nil?,
        require_minimum_team_size: type != "team" || team.present?
      ).success?
    end

    def filter_by_event_status(criteria, status)
      now = Time.current
      case status
      when "upcoming" then criteria.where(:starts_at.gt => now)
      when "registration_open" then criteria.where(:registration_opens_at.lte => now, :registration_closes_at.gte => now)
      when "ongoing" then criteria.where(:starts_at.lte => now, :ends_at.gte => now)
      when "submission_open" then criteria.where(:starts_at.lte => now, :submission_deadline.gte => now)
      when "completed" then criteria.where(:ends_at.lt => now)
      else criteria
      end
    end

    def activity_records(memberships, team_ids)
      entries = AuthenticationAuditLog.where(target_user_id: current_user.id).to_a
      entries += ParticipantActivity.where(user_id: current_user.id).to_a
      entries += TeamActivity.where(:team_id.in => team_ids).to_a
      entries += memberships
      entries += projects_for(team_ids).to_a
      entries += submissions_for(team_ids).to_a
      entries.sort_by { |entry| entry.created_at || Time.at(0) }.reverse
    end

    def learning_skills
      Public::SkillsController::SKILL_CATEGORIES.flat_map do |category|
        category[:skills].map do |name, description, icon|
          { name: name, description: description, icon: icon, slug: name.parameterize, category: category[:name] }
        end
      end
    end

    def profile_completion
      fields = [ current_user.full_name, current_user.username, current_user.bio, current_user.phone_number, current_user.profile_image ]
      ((fields.count(&:present?).to_f / fields.length) * 100).round
    end

    def parsed_date(value)
      return if value.blank?

      Date.iso8601(value)
    rescue Date::Error
      nil
    end

    def hackathon_sort
      case @filters[:sort]
      when "starts_at_desc" then { starts_at: :desc }
      when "title_asc" then { title: :asc }
      else { starts_at: :asc }
      end
    end

    def profile_params
      params.permit(:full_name, :username, :bio, :phone_number, :profile_media_id)
    end

    def settings_params
      params.permit(
        :preferred_language,
        :timezone,
        notification_preferences: %i[email product_updates event_reminders]
      )
    end
  end
end
