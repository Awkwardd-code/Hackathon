require "csv"

module Organizations
  class WorkspacesController < ApplicationController
    layout "organization_dashboard"

    PAGES = {
      "overview" => [ "Organization overview", "Your competition command center.", "OVERVIEW" ],
      "hackathons" => [ "My hackathons", "Manage, monitor, and organize your competitions.", "HACKATHONS" ],
      "hackathon_new" => [ "Create a hackathon", "Plan an event with a guided, seven-step setup.", "HACKATHONS" ],
      "hackathon_edit" => [ "Edit hackathon", "Review the event configuration and its current integration status.", "HACKATHONS" ],
      "hackathon_detail" => [ "Hackathon workspace", "Competition details and management tools.", "HACKATHONS" ],
      "registrations" => [ "Registrations", "Review saved participant registrations for your hackathons.", "PARTICIPANTS" ],
      "registration_detail" => [ "Registration details", "Review the selected registration for your organization-owned hackathon.", "PARTICIPANTS" ],
      "participants" => [ "Participants", "View team members associated with your competitions.", "PARTICIPANTS" ],
      "teams" => [ "Teams", "See teams associated with your competitions.", "PARTICIPANTS" ],
      "invitations" => [ "Invitations", "Manage organization and competition invitations.", "PARTICIPANTS" ],
      "submissions" => [ "Submissions", "Monitor project submissions across your competitions.", "COMPETITION MANAGEMENT" ],
      "submission_detail" => [ "Submission details", "Review project information connected to this organization.", "COMPETITION MANAGEMENT" ],
      "judges" => [ "Judges", "Review judge assignments associated with your competitions.", "COMPETITION MANAGEMENT" ],
      "judging" => [ "Judging progress", "Understand evaluation activity and outstanding integration needs.", "COMPETITION MANAGEMENT" ],
      "results" => [ "Results & rankings", "Review evaluation records before results workflows are connected.", "COMPETITION MANAGEMENT" ],
      "announcements" => [ "Announcements", "View announcements attached to your competitions.", "COMPETITION MANAGEMENT" ],
      "analytics" => [ "Performance analytics", "Explore metrics backed by currently available records.", "ANALYTICS" ],
      "profile" => [ "Organization profile", "Manage your organization's public profile.", "ORGANIZATION" ],
      "team_members" => [ "Team members", "Invite colleagues and manage organization access.", "ORGANIZATION" ],
      "verification" => [ "Verification", "Organization verification status and next steps.", "ORGANIZATION" ],
      "settings" => [ "Organization settings", "Manage workspace preferences and visibility.", "ORGANIZATION" ],
      "notifications" => [ "Notifications", "Review event and organization updates.", "ACCOUNT" ],
      "security" => [ "Security", "Manage the security of your signed-in account.", "ACCOUNT" ],
      "help" => [ "Help & support", "Find guidance for managing your NEXORA workspace.", "ACCOUNT" ]
    }.freeze

    def show
      @page_key = params[:page]
      @page = PAGES[@page_key]
      return head :not_found unless @page

      load_organization_data
      load_selected_hackathon if %w[hackathon_detail hackathon_edit].include?(@page_key)
      load_selected_submission if @page_key == "submission_detail"
      load_selected_registration if @page_key == "registration_detail"
      return if performed?

      @hackathon = Hackathon.new if @page_key == "hackathon_new"
      @organization = @organizations.first || Organization.new(status: "pending") if @page_key == "profile"
      @stats = [
        [ "Hackathons", @hackathons.length, "Created by this organization" ],
        [ "Published", @hackathons.count { |record| record.status == "published" }, "Public-ready events" ],
        [ "Drafts", @hackathons.count { |record| record.status == "draft" }, "Private saved events" ],
        [ "Pending approval", @hackathons.count { |record| record.status == "pending_approval" }, "Awaiting administrator review" ],
        [ "Registrations", @registrations.length, "Across this organization's hackathons" ],
        [ "Active events", @hackathons.count { |record| record.status == "published" && record.starts_at && record.ends_at && record.starts_at <= Time.current && record.ends_at >= Time.current }, "Published and within event dates" ],
        [ "Completed", @hackathons.count { |record| %w[archived published].include?(record.status) && record.ends_at && record.ends_at < Time.current }, "Published event dates have passed" ],
        [ "Announcements", @announcements.length, "Organization event updates" ],
        [ "Members", @memberships.length + @organizations.count(&:owner_id), "Owners and invited members" ]
      ]
      @records = case @page_key
      when "hackathons", "hackathon_detail", "hackathon_edit" then @hackathons
      when "submissions", "judging" then @submissions
      when "registrations" then @registrations
      when "teams" then @teams
      when "participants" then @team_members
      when "judges" then @judges
      when "announcements" then @announcements
      when "team_members" then @members
      when "invitations" then @invitations
      when "results" then []
      else []
      end
      @records = @records.select { |record| record.status.to_s == params[:status] } if params[:status].present?
      @organization ||= @organizations.first
      @workspace_kind = "organization"
      @workspace_navigation = navigation
    end

    def update_profile
      @organization = Organization.for_user(current_user).first
      if @organization
        return head :forbidden unless @organization.can_manage?(current_user)
      else
        @organization = Organization.new(owner: current_user, status: "pending")
      end

      attributes = organization_params
      @organization.assign_attributes(attributes.except(:logo_media_id))
      if attributes[:logo_media_id].present?
        unless BSON::ObjectId.legal?(attributes[:logo_media_id])
          return redirect_to "/organization/profile", alert: "The selected logo is invalid."
        end
        asset = MediaAsset.where(id: attributes[:logo_media_id], user_id: current_user.id, purpose: "organization_logo").first
        return head :forbidden unless asset

        @organization.logo_media_id = asset.id
        @organization.logo_url = asset.secure_url
      end
      if @organization.save
        redirect_to "/organization/profile", notice: "Organization profile saved."
      else
        redirect_to "/organization/profile", alert: @organization.errors.full_messages.to_sentence
      end
    end

    def update_settings
      @organization = Organization.for_user(current_user).first
      return redirect_to("/organization/profile", alert: "Create an organization profile first.") unless @organization
      return head :forbidden unless @organization.can_manage?(current_user)

      values = params.require(:settings).permit(:email_status_updates, :public_profile, :default_event_visibility)
      @organization.settings = {
        "email_status_updates" => ActiveModel::Type::Boolean.new.cast(values[:email_status_updates]),
        "public_profile" => ActiveModel::Type::Boolean.new.cast(values[:public_profile]),
        "default_event_visibility" => %w[private public].include?(values[:default_event_visibility]) ? values[:default_event_visibility] : "private"
      }
      if @organization.save
        redirect_to "/organization/settings", notice: "Organization settings saved."
      else
        redirect_to "/organization/settings", alert: @organization.errors.full_messages.to_sentence
      end
    end

    def request_submission_revision
      load_organization_data
      submission = @submissions.find { |record| record.id.to_s == params[:id].to_s }
      return head :not_found unless submission
      return head :forbidden unless @organizations.any? { |organization| organization.can_manage?(current_user) && organization.id == submission.hackathon.organization_id }

      values = params.require(:revision).permit(:reason, :deadline)
      result = SubmissionService.request_revision(
        actor: current_user,
        submission:,
        reason: values[:reason],
        deadline: values[:deadline]
      )
      if result.success?
        redirect_to organization_submission_path(submission.id), notice: "Revision request sent to the project participants."
      else
        redirect_to organization_submission_path(submission.id), alert: result.errors.to_sentence
      end
    end

    def export_registrations
      load_organization_data
      rows = @registrations.map do |registration|
        [
          registration.id,
          registration.user&.full_name,
          registration.user&.email,
          registration.hackathon&.title,
          registration.team&.name,
          registration.participation_type,
          registration.status,
          registration.created_at&.iso8601,
          registration.answers.to_json,
          registration.document_media_ids.length,
          registration.is_demo? ? "demo" : "live"
        ]
      end
      csv = CSV.generate do |output|
        output << %w[registration_id participant_name email hackathon team participation_type status registered_at answers document_count record_type]
        rows.each { |row| output << row }
      end
      send_data csv, filename: "nexora-registrations-#{Date.current}.csv", type: "text/csv; charset=utf-8"
    end

    def export_submissions
      load_organization_data
      rows = @submissions.map do |submission|
        [
          submission.id,
          submission.title,
          submission.hackathon&.title,
          submission.team&.name,
          submission.participant&.full_name,
          submission.version,
          submission.status,
          submission.submitted_at&.iso8601,
          submission.repository_url,
          submission.demo_url,
          submission.is_demo? ? "demo" : "live"
        ]
      end
      csv = CSV.generate do |output|
        output << %w[submission_id project hackathon team submitted_by version status submitted_at repository_url demo_url record_type]
        rows.each { |row| output << row }
      end
      send_data csv, filename: "nexora-submissions-#{Date.current}.csv", type: "text/csv; charset=utf-8"
    end

    def logout
      revoke_current_authentication_session
      redirect_to login_path, notice: "You have been signed out."
    end

    private

    def load_organization_data
      @organizations = Organization.for_user(current_user).order_by(created_at: :asc).to_a
      organization_ids = @organizations.map(&:id)
      @hackathons = Hackathon.where(:organization_id.in => organization_ids).order_by(created_at: :desc).to_a
      hackathon_ids = @hackathons.map(&:id)
      @submissions = Submission.where(:hackathon_id.in => hackathon_ids).to_a
      submission_ids = @submissions.map(&:id)
      @evaluations = Evaluation.where(:submission_id.in => submission_ids).to_a
      @teams = Team.where(:hackathon_id.in => hackathon_ids).to_a
      team_ids = @teams.map(&:id)
      @team_members = TeamMember.where(:team_id.in => team_ids).to_a
      @judges = Judge.where(:hackathon_id.in => hackathon_ids).to_a
      @announcements = (
        Announcement.where(:hackathon_id.in => hackathon_ids).to_a +
        Announcement.where(:organization_id.in => organization_ids).to_a
      ).uniq(&:id)
      @registrations = Registration.where(:hackathon_id.in => hackathon_ids).order_by(created_at: :desc).to_a
      @memberships = OrganizationMembership.where(:organization_id.in => organization_ids).to_a
      member_ids = @memberships.map(&:user_id).uniq
      owners = @organizations.map(&:owner).compact
      @members = (User.where(:id.in => member_ids).order_by(created_at: :asc).to_a + owners).uniq(&:id)
      @invitations = OrganizationInvitation.where(:organization_id.in => organization_ids).order_by(created_at: :desc).limit(100).to_a
      @notifications = Notification.where(user_id: current_user.id).order_by(created_at: :desc).limit(100).to_a
      @recent_activities = (
        @hackathons.map { |event| { title: event.title.presence || "Untitled hackathon", kind: "Hackathon #{event.status.humanize.downcase}", created_at: event.created_at, path: "/organization/hackathons/#{event.id}" } } +
        @announcements.map { |announcement| { title: announcement.title, kind: announcement.published_at ? "Announcement published" : "Announcement drafted", created_at: announcement.created_at, path: "/organization/announcements" } }
      ).sort_by { |activity| activity[:created_at] || Time.at(0) }.reverse.first(8)
    end

    def load_selected_hackathon
      @hackathon = @hackathons.find { |record| record.id.to_s == params[:id].to_s }
      head :not_found unless @hackathon
    end

    def load_selected_submission
      @submission = @submissions.find { |record| record.id.to_s == params[:id].to_s }
      head :not_found unless @submission
    end

    def load_selected_registration
      @registration = @registrations.find { |record| record.id.to_s == params[:id].to_s }
      head :not_found unless @registration
      @registration_documents = MediaAsset.where(:id.in => @registration.document_media_ids).to_a if @registration
    end

    def organization_params
      params.require(:organization).permit(:name, :description, :website_url, :country, :city, :logo_media_id)
    end

    def navigation
      [
        [ "OVERVIEW", [ [ "Dashboard", "/organization/dashboard", "overview" ] ] ],
        [ "HACKATHONS", [
          [ "All Hackathons", "/organization/hackathons", "hackathons" ],
          [ "Create Hackathon", "/organization/hackathons/new", "hackathon_new" ],
          [ "Drafts", "/organization/hackathons?status=draft", "hackathons" ],
          [ "Published", "/organization/hackathons?status=published", "hackathons" ],
          [ "Completed", "/organization/hackathons?status=completed", "hackathons" ]
        ] ],
        [ "PARTICIPANTS", [
          [ "Registrations", "/organization/registrations", "registrations" ],
          [ "Participants", "/organization/participants", "participants" ],
          [ "Teams", "/organization/teams", "teams" ],
          [ "Invitations", "/organization/invitations", "invitations" ]
        ] ],
        [ "COMPETITION", [
          [ "Submissions", "/organization/submissions", "submissions" ],
          [ "Judging progress", "/organization/judging", "judging" ],
          [ "Results & rankings", "/organization/results", "results" ],
          [ "Announcements", "/organization/announcements", "announcements" ]
        ] ],
        [ "ANALYTICS", [ [ "Performance", "/organization/analytics", "analytics" ] ] ],
        [ "ORGANIZATION", [
          [ "Profile", "/organization/profile", "profile" ],
          [ "Team members", "/organization/team-members", "team_members" ],
          [ "Verification", "/organization/verification", "verification" ],
          [ "Settings", "/organization/settings", "settings" ]
        ] ],
        [ "ACCOUNT", [
          [ "Notifications", "/organization/notifications", "notifications" ],
          [ "Help & support", "/organization/help", "help" ],
          [ "Security", "/organization/security", "security" ]
        ] ]
      ]
    end
  end
end
