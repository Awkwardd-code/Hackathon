module Admin
  class WorkspaceController < BaseController
    PAGE_TITLES = {
      "platform_configuration" => "Platform Configuration",
      "feature_management" => "Feature Management",
      "maintenance_mode" => "Maintenance Mode",
      "participants" => "Participant Directory",
      "administrators" => "Administrator Directory",
      "pending_hackathons" => "Hackathon Approval Queue",
      "registrations" => "Registrations",
      "teams" => "Teams",
      "team_detail" => "Team Details",
      "projects" => "Projects",
      "project_detail" => "Project Details",
      "submissions" => "Projects & Submissions",
      "submission_detail" => "Submission Details",
      "submission_reports" => "Submission Reports",
      "judge_applications" => "Judge Applications",
      "judge_assignments" => "Judge Assignments",
      "review_monitoring" => "Review Monitoring",
      "revision_requests" => "Revision Requests",
      "reports" => "Reports & Complaints",
      "content_moderation" => "Content Moderation",
      "user_violations" => "User Violations",
      "ip_reports" => "Intellectual Property Reports",
      "security_reports" => "Security Reports",
      "moderation_history" => "Moderation History",
      "verification_center" => "Verification Center",
      "content_center" => "Content Management",
      "homepage_content" => "Homepage Content",
      "articles" => "News & Articles",
      "learning_content" => "Learning Content",
      "career_content" => "Careers",
      "bounty_content" => "Bounties",
      "faq_content" => "FAQ Management",
      "help_center_content" => "Help Center Management",
      "legal_documents" => "Legal Documents",
      "analytics" => "Platform Analytics",
      "user_analytics" => "User Analytics",
      "hackathon_analytics" => "Hackathon Analytics",
      "participation_analytics" => "Participation Analytics",
      "engagement_analytics" => "Engagement Analytics",
      "financial_analytics" => "Financial Reports",
      "custom_reports" => "Custom Reports",
      "reports_center" => "Reports Center",
      "notifications" => "Notifications",
      "announcements" => "Announcements",
      "contact_inquiries" => "Contact Inquiries",
      "support" => "Support Tickets",
      "security_overview" => "Security Overview",
      "audit_logs" => "Audit Logs",
      "active_sessions" => "Active Administrator Sessions",
      "login_activity" => "Login Activity",
      "access_control" => "Access Control",
      "system_health" => "System Health",
      "application_errors" => "Application Errors",
      "admin_profile" => "Administrator Profile",
      "admin_team" => "Administrator Team",
      "roles_permissions" => "Roles & Permissions",
      "general_settings" => "General Settings",
      "integrations" => "Integrations",
      "backup_recovery" => "Backup & Recovery"
    }.freeze

    PAGE_DESCRIPTIONS = {
      "platform_configuration" => "Review platform settings available in this application.",
      "feature_management" => "Review implemented feature areas and their current integration status.",
      "maintenance_mode" => "Maintenance mode controls are not connected to a persisted setting.",
      "pending_hackathons" => "Review the approval workflow supported by the current hackathon model.",
      "registrations" => "Review participant registrations currently stored in NEXORA.",
      "teams" => "Review teams and memberships currently stored in NEXORA.",
      "team_detail" => "Inspect the selected team and its linked records.",
      "projects" => "Review project records associated with hackathons.",
      "project_detail" => "Inspect project details and linked submission versions.",
      "submissions" => "Review project submissions currently stored in NEXORA.",
      "submission_detail" => "Inspect a submission and its linked evaluation records.",
      "judge_assignments" => "Review judge-to-hackathon associations currently stored in NEXORA.",
      "review_monitoring" => "Review evaluation records; assignment queues and review deadlines are not modeled.",
      "announcements" => "Review announcement records currently available in the application.",
      "verification_center" => "Review account approval states and organization status fields currently modeled.",
      "analytics" => "Explore counts derived from current application records; historical event analytics are limited.",
      "user_analytics" => "Review account totals and roles using current user records.",
      "hackathon_analytics" => "Review current hackathon records and their modelled status and dates.",
      "participation_analytics" => "Review current registration, team, and submission totals.",
      "engagement_analytics" => "Engagement event tracking is not currently implemented.",
      "financial_analytics" => "No payment, billing, or financial reporting model is connected.",
      "security_overview" => "Review authentication audit events and active account safeguards.",
      "audit_logs" => "Inspect authentication audit records; this is not a complete audit of all platform changes.",
      "active_sessions" => "Review non-revoked administrator sessions without exposing session tokens.",
      "login_activity" => "Review authentication events recorded by the current application.",
      "system_health" => "See which service checks are observable from this request and which are not monitored.",
      "application_errors" => "No centralized application error reporting or log viewer is configured.",
      "integrations" => "Review integration configuration status without revealing credentials.",
      "backup_recovery" => "No backup history or restore operation is connected to this application."
    }.freeze

    PAGE_LIMITATIONS = {
      "platform_configuration" => "General configuration is controlled by deployment environment settings; no editable admin settings store exists.",
      "feature_management" => "Feature flags and enable/disable controls are not modeled.",
      "maintenance_mode" => "No maintenance-mode switch or maintenance banner setting is implemented.",
      "pending_hackathons" => "Hackathons have a status field, but no approval queue or review-decision history is modeled.",
      "registrations" => "Registration records are available; participant application and approval actions are not connected.",
      "submission_reports" => "Submission report and flag records are not modeled.",
      "project_detail" => "Private project documents are not exposed in the administrator workspace by default.",
      "judge_applications" => "Judge applications, supporting documents, and approval decisions are not modeled.",
      "security_reports" => "No security report inbox or verified reporting recipient is configured.",
      "judge_assignments" => "Judge associations identify a hackathon and judge; submission-level assignment management is not implemented.",
      "review_monitoring" => "Evaluations can be stored, but criteria, due dates, and judge assignment queues are not modeled.",
      "revision_requests" => "Revision requests and participant resubmission are connected; automated reminders and judge review workflow belong to Part 4.",
      "reports" => "No report, complaint, or case-management model is connected.",
      "content_moderation" => "Moderation queues, content snapshots, and hide/restore actions are not implemented.",
      "user_violations" => "Violation records and enforcement history are not modeled.",
      "ip_reports" => "Intellectual-property complaint records and a designated review process are not configured.",
      "moderation_history" => "Moderation actions are not persisted as a dedicated history.",
      "verification_center" => "User account states and an organization status field exist; document review and decision history do not.",
      "content_center" => "The application does not provide a unified CMS or content publishing workflow.",
      "homepage_content" => "Homepage sections are application templates rather than editable admin content.",
      "articles" => "There is no article CMS model or editor workflow.",
      "learning_content" => "Learning resources are defined in application code; no admin editor or learner-progress analytics are connected.",
      "career_content" => "Career listings are preview content; no persistent career management workflow is implemented.",
      "bounty_content" => "Bounty claim, reward, and publishing workflows are not connected.",
      "faq_content" => "Public FAQ entries are currently application-defined and cannot be edited here.",
      "help_center_content" => "Help articles are currently application-defined and cannot be edited here.",
      "legal_documents" => "Legal pages are application-defined drafts; versioning and publishing controls are not implemented.",
      "notifications" => nil,
      "contact_inquiries" => "Contact forms are frontend previews and do not create support tickets.",
      "support" => nil,
      "access_control" => "Administrator roles and permission matrices are not implemented; current access uses the administrator account role.",
      "application_errors" => "Application exceptions are not forwarded to a centralized error-tracking service.",
      "backup_recovery" => "Backup schedules, backup records, and restore controls are not available."
    }.freeze

    def show
      @page_key = params[:page]
      return head :not_found unless PAGE_TITLES.key?(@page_key)

      @page_title = PAGE_TITLES.fetch(@page_key)
      @page_description = PAGE_DESCRIPTIONS.fetch(@page_key, "Administrative workspace for #{@page_title.downcase}.")
      @page_limitation = PAGE_LIMITATIONS[@page_key]
      @active_page = @page_key
      @admin_table = table_for(@page_key)
      @analytics_metrics = analytics_metrics if @page_key.start_with?("analytics", "user_analytics", "hackathon_analytics", "participation_analytics")
      @integration_status = integration_status if @page_key == "integrations"
      @verification_counts = verification_counts if @page_key == "verification_center"
      @content_inventory = content_inventory if @page_key == "content_center"
      load_integration_records if %w[general_settings notifications support audit_logs].include?(@page_key)
      load_detail if %w[team_detail project_detail submission_detail].include?(@page_key)
    end

    def update_general_settings
      values = params.require(:settings).permit(:platform_name, :support_email, :maintenance_mode)
      PlatformSetting.write!("platform_name", values[:platform_name].presence || "NEXORA")
      PlatformSetting.write!("support_email", values[:support_email])
      PlatformSetting.write!("maintenance_mode", ActiveModel::Type::Boolean.new.cast(values[:maintenance_mode]) ? "true" : "false")
      PlatformAuditService.record!(
        actor: current_user,
        action: "update_platform_settings",
        entity: PlatformSetting.where(key: "platform_name").first,
        details: values.to_h,
        ip_address: request.remote_ip
      )
      redirect_to admin_general_settings_path, notice: "Platform settings saved."
    end

    def update_support_ticket
      ticket = SupportTicket.where(id: params[:id]).first
      return head :not_found unless ticket

      values = params.require(:ticket).permit(:status, :priority, :resolution)
      ticket.assign_attributes(values.to_h)
      ticket.assignee ||= current_user
      ticket.assigned_at ||= Time.current
      ticket.resolved_at = Time.current if %w[resolved closed].include?(ticket.status)
      if ticket.save
        PlatformAuditService.record!(actor: current_user, action: "update_support_ticket", entity: ticket, details: values.to_h, ip_address: request.remote_ip)
        redirect_to admin_support_path, notice: "Support ticket updated."
      else
        redirect_to admin_support_path, alert: ticket.errors.full_messages.to_sentence
      end
    end

    def send_notification
      values = params.require(:notification).permit(:title, :body, :role)
      return redirect_to admin_communications_notifications_path, alert: "Title and body are required." if values[:title].blank? || values[:body].blank?

      users = values[:role].present? && values[:role] != "all" ? User.where(role: values[:role]) : User.all
      count = 0
      users.each do |user|
        Notification.create!(user:, title: values[:title], body: values[:body], notification_type: "platform_announcement", delivery_status: "queued")
        count += 1
      end
      PlatformAuditService.record!(
        actor: current_user,
        action: "send_platform_notification",
        entity: current_user,
        details: values.to_h.merge(recipient_count: count),
        ip_address: request.remote_ip
      )
      redirect_to admin_communications_notifications_path, notice: "#{count} notifications queued."
    end

    def request_submission_revision
      return head :not_found unless BSON::ObjectId.legal?(params[:id])

      submission = Submission.where(id: params[:id]).first
      return head :not_found unless submission

      values = params.require(:revision).permit(:reason, :deadline)
      result = SubmissionService.request_revision(
        actor: current_user,
        submission:,
        reason: values[:reason],
        deadline: values[:deadline]
      )
      destination = admin_submission_detail_path(submission.id)
      if result.success?
        redirect_to destination, notice: "Revision request sent to the project participants."
      else
        redirect_to destination, alert: result.errors.to_sentence
      end
    end

    private

    def load_integration_records
      @platform_settings = {
        platform_name: PlatformSetting.read("platform_name", default: "NEXORA"),
        support_email: PlatformSetting.read("support_email", default: ""),
        maintenance_mode: PlatformSetting.read("maintenance_mode", default: "false") == "true"
      }
      @support_tickets = SupportTicket.order_by(created_at: :desc).limit(100).to_a if @page_key == "support"
      @platform_audit_logs = PlatformAuditLog.order_by(created_at: :desc).limit(100).to_a if @page_key == "audit_logs"
    end

    def table_for(page)
      case page
      when "teams"
        teams_table
      when "projects"
        projects_table
      when "registrations"
        registrations_table
      when "submissions"
        submissions_table
      when "judge_assignments"
        judge_assignments_table
      when "review_monitoring"
        evaluations_table
      when "announcements"
        announcements_table
      when "audit_logs", "security_overview", "login_activity"
        audit_logs_table
      when "active_sessions"
        admin_sessions_table
      when "admin_team"
        users_table(User.where(role: "administrator").order_by(created_at: :desc).limit(100).to_a)
      when "verification_center"
        users_table(User.where(account_status: "pending_approval").order_by(created_at: :asc).limit(100).to_a)
      end
    end

    def teams_table
      teams = Team.order_by(created_at: :desc).limit(100).to_a
      table(
        "Latest teams",
        [ [ :name, "Team" ], [ :hackathon, "Hackathon" ], [ :members, "Members" ], [ :created_at, "Created" ] ],
        teams.map do |team|
          {
            name: team.name.presence || "Untitled team",
            hackathon: team.hackathon&.title || "Not linked",
            members: team.team_members.count.to_s,
            created_at: admin_date(team.created_at),
            path: "/admin/teams/#{team.id}"
          }
        end
      )
    end

    def registrations_table
      registrations = Registration.order_by(created_at: :desc).limit(100).to_a
      table(
        "Latest registrations",
        [ [ :participant, "Participant" ], [ :hackathon, "Hackathon" ], [ :team, "Team" ], [ :status, "Status" ], [ :created_at, "Registered" ] ],
        registrations.map do |registration|
          {
            participant: "#{registration.user&.full_name || registration.user&.email || "User unavailable"}#{registration.is_demo? ? " (Demo)" : ""}",
            hackathon: registration.hackathon&.title || "Hackathon unavailable",
            team: registration.team&.name || "Individual",
            status: registration.status,
            created_at: admin_date(registration.created_at)
          }
        end
      )
    end

    def submissions_table
      submissions = Submission.order_by(created_at: :desc).limit(100).to_a
      table(
        "Latest submissions",
        [ [ :title, "Project" ], [ :team, "Team" ], [ :hackathon, "Hackathon" ], [ :status, "Status" ], [ :created_at, "Submitted" ] ],
        submissions.map do |submission|
          {
            title: "#{submission.title.presence || "Untitled project"}#{submission.is_demo? ? " (Demo)" : ""}",
            team: submission.team&.name || "Not linked",
            hackathon: submission.hackathon&.title || "Not linked",
            status: submission.status,
            created_at: admin_date(submission.created_at),
            path: "/admin/submissions/#{submission.id}"
          }
        end
      )
    end

    def projects_table
      projects = Project.order_by(created_at: :desc).limit(100).to_a
      table(
        "Latest projects",
        [ [ :title, "Project" ], [ :owner, "Owner" ], [ :team, "Team" ], [ :hackathon, "Hackathon" ], [ :status, "Status" ], [ :updated_at, "Updated" ] ],
        projects.map do |project|
          {
            title: "#{project.title.presence || "Untitled project"}#{project.is_demo? ? " (Demo)" : ""}",
            owner: project.owner&.full_name || "Participant unavailable",
            team: project.team&.name || "Individual",
            hackathon: project.hackathon&.title || "Not linked",
            status: project.status,
            updated_at: admin_date(project.updated_at),
            path: admin_project_detail_path(project.id)
          }
        end
      )
    end

    def judge_assignments_table
      judges = Judge.order_by(created_at: :desc).limit(100).to_a
      table(
        "Judge-to-hackathon associations",
        [ [ :judge, "Judge" ], [ :hackathon, "Hackathon" ], [ :expertise, "Specialization" ], [ :created_at, "Associated" ] ],
        judges.map do |judge|
          {
            judge: judge.user&.full_name || judge.user&.email || "User unavailable",
            hackathon: judge.hackathon&.title || "Hackathon unavailable",
            expertise: judge.specialization.presence || "Not provided",
            created_at: admin_date(judge.created_at)
          }
        end
      )
    end

    def evaluations_table
      evaluations = Evaluation.order_by(created_at: :desc).limit(100).to_a
      table(
        "Evaluation records",
        [ [ :submission, "Submission" ], [ :judge, "Judge" ], [ :scores, "Scores" ], [ :created_at, "Recorded" ] ],
        evaluations.map do |evaluation|
          {
            submission: evaluation.submission&.title || "Submission unavailable",
            judge: evaluation.judge&.user&.full_name || "Judge unavailable",
            scores: evaluation.scores.count.to_s,
            created_at: admin_date(evaluation.created_at),
            path: evaluation.submission ? "/admin/submissions/#{evaluation.submission.id}" : nil
          }
        end
      )
    end

    def announcements_table
      announcements = Announcement.order_by(created_at: :desc).limit(100).to_a
      table(
        "Announcement records",
        [ [ :title, "Title" ], [ :scope, "Scope" ], [ :status, "Status" ], [ :created_at, "Created" ] ],
        announcements.map do |announcement|
          {
            title: announcement.title,
            scope: announcement.hackathon&.title || "Platform",
            status: announcement.published_at.present? ? "published" : "draft",
            created_at: admin_date(announcement.created_at)
          }
        end
      )
    end

    def audit_logs_table
      logs = AuthenticationAuditLog.order_by(created_at: :desc).limit(100).to_a
      user_ids = logs.flat_map { |log| [ log.actor_user_id, log.target_user_id ] }.compact.uniq
      users = User.where(:id.in => user_ids).to_a.index_by { |user| user.id.to_s }
      table(
        "Authentication audit events",
        [ [ :event, "Event" ], [ :actor, "Actor" ], [ :target, "Target" ], [ :created_at, "Timestamp" ] ],
        logs.map do |log|
          {
            event: log.event_type.humanize,
            actor: users[log.actor_user_id.to_s]&.full_name || "System",
            target: users[log.target_user_id.to_s]&.full_name || "Not applicable",
            created_at: admin_date(log.created_at)
          }
        end,
        note: "These immutable authentication audit records do not represent a complete log of all platform or content changes. Raw tokens and audit metadata are not displayed."
      )
    end

    def admin_sessions_table
      admin_ids = User.where(role: "administrator").pluck(:id)
      sessions = AuthenticationSession.where(:user_id.in => admin_ids, revoked_at: nil)
        .where(:expires_at.gt => Time.current)
        .order_by(last_activity_at: :desc)
        .limit(100)
        .to_a
      users = User.where(:id.in => sessions.map(&:user_id).uniq).to_a.index_by { |user| user.id.to_s }
      table(
        "Current administrator sessions",
        [ [ :administrator, "Administrator" ], [ :device, "Device" ], [ :created_at, "Created" ], [ :last_activity, "Last activity" ], [ :status, "Status" ] ],
        sessions.map do |session|
          {
            administrator: users[session.user_id.to_s]&.full_name || "User unavailable",
            device: session.device_information.presence || session.user_agent.to_s.truncate(80).presence || "Not recorded",
            created_at: admin_date(session.created_at),
            last_activity: admin_date(session.last_activity_at),
            status: "active"
          }
        end,
        note: "Session tokens and IP addresses are intentionally excluded. Session revocation for other administrators is not available."
      )
    end

    def users_table(users)
      table(
        "Administrator accounts",
        [ [ :name, "Name" ], [ :email, "Email" ], [ :status, "Status" ], [ :created_at, "Created" ] ],
        users.map do |user|
          {
            name: user.full_name,
            email: user.email,
            status: user.account_status,
            created_at: admin_date(user.created_at),
            path: "/admin/users/#{user.id}"
          }
        end
      )
    end

    def table(title, columns, rows, note: nil)
      { title: title, columns: columns, rows: rows, note: note }
    end

    def analytics_metrics
      [
        { label: "User accounts", value: User.count, path: "/admin/users", note: "Current records" },
        { label: "Organizations", value: Organization.count, path: "/admin/organizations", note: "Current records" },
        { label: "Hackathons", value: Hackathon.count, path: "/admin/hackathons", note: "Current records" },
        { label: "Registrations", value: Registration.count, path: "/admin/registrations", note: "Current records" },
        { label: "Teams", value: Team.count, path: "/admin/teams", note: "Current records" },
        { label: "Submissions", value: Submission.count, path: "/admin/submissions", note: "Current records" },
        { label: "Evaluations", value: Evaluation.count, path: "/admin/judging/reviews", note: "Current records" }
      ]
    end

    def integration_status
      [
        { name: "Google OAuth", status: Authentication::Configuration.google_oauth_configured? ? "Configured" : "Not configured", detail: "Credential values are never displayed." },
        { name: "SMTP email", status: Authentication::Configuration.smtp_configured? ? "Configured; not delivery-tested" : "Not configured", detail: "Configuration does not confirm provider availability." },
        { name: "MongoDB", status: "Connected for this page request", detail: "No continuous monitoring is configured." },
        { name: "Cloudinary", status: ENV["CLOUDINARY_URL"].present? ? "Configured; not upload-tested" : "Not configured", detail: "Image uploads use the shared media service. Credential values are never displayed." },
        { name: "Analytics provider", status: "Not connected", detail: "No analytics-provider integration is configured." },
        { name: "External monitoring", status: "Not connected", detail: "No live health-check integration is configured." }
      ]
    end

    def verification_counts
      @pending_approval_users = User.where(account_status: "pending_approval").order_by(created_at: :asc).limit(100).to_a
      @pending_verification_users = User.where(account_status: "pending_verification").order_by(created_at: :asc).limit(100).to_a
      @pending_organizations = Organization.where(status: "pending").order_by(created_at: :asc).limit(100).to_a
    end

    def load_detail
      @detail_record = if @page_key == "team_detail"
        Team.find(params[:id])
      elsif @page_key == "project_detail"
        Project.find(params[:id])
      else
        Submission.find(params[:id])
      end
      @detail_members = @detail_record.team_members.order_by(created_at: :asc).to_a if @page_key == "team_detail"
      @detail_submissions = @detail_record.submissions.order_by(created_at: :desc).to_a if @page_key == "team_detail"
      @detail_submissions = @detail_record.submissions.order_by(version: :desc).to_a if @page_key == "project_detail"
      @detail_evaluations = @detail_record.evaluations.order_by(created_at: :desc).to_a if @page_key == "submission_detail"
    end

    def content_inventory
      [
        { title: "Announcements", count: Announcement.count, path: "/admin/communications/announcements", state: "Stored records; editing unavailable" },
        { title: "FAQ", count: Public::FaqsController::QUESTIONS.length, path: "/admin/content/faq", state: "Application-defined content" },
        { title: "Help center", count: Public::HelpCenterController::ARTICLES.length, path: "/admin/content/help-center", state: "Application-defined content" },
        { title: "Legal documents", count: Public::PagesController::LEGAL_SECTIONS.length, path: "/admin/content/legal", state: "Drafts; versioning unavailable" },
        { title: "Learning", count: nil, path: "/admin/content/learning", state: "No admin content model" },
        { title: "Careers", count: nil, path: "/admin/content/careers", state: "Preview listings; no CMS" },
        { title: "Bounties", count: nil, path: "/admin/content/bounties", state: "No management workflow" },
        { title: "Homepage", count: nil, path: "/admin/content/homepage", state: "Application templates" }
      ]
    end
  end
end
