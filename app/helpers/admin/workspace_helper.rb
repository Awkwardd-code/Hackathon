module Admin
  module WorkspaceHelper
    NAVIGATION_GROUPS = [
      {
        title: "Overview",
        items: [
          [ "Admin dashboard", "/admin/dashboard" ],
          [ "Platform overview", "/admin/platform/overview" ]
        ]
      },
      {
        title: "Platform management",
        items: [
          [ "Platform configuration", "/admin/platform/configuration" ],
          [ "Feature management", "/admin/platform/features" ],
          [ "Platform announcements", "/admin/communications/announcements" ],
          [ "Maintenance mode", "/admin/platform/maintenance" ]
        ]
      },
      {
        title: "User management",
        items: [
          [ "All users", "/admin/users" ],
          [ "Participants", "/admin/participants" ],
          [ "Organizations", "/admin/organizations" ],
          [ "Judges", "/admin/judges" ],
          [ "Administrators", "/admin/administrators" ],
          [ "Pending accounts", "/admin/users?status=pending_verification" ],
          [ "Suspended accounts", "/admin/users?status=suspended" ],
          [ "Verification requests", "/admin/verification" ]
        ]
      },
      {
        title: "Hackathon management",
        items: [
          [ "All hackathons", "/admin/hackathons" ],
          [ "Pending approval", "/admin/hackathons/pending" ],
          [ "Published", "/admin/hackathons?status=published" ],
          [ "Ongoing", "/admin/hackathons?status=ongoing" ],
          [ "Completed", "/admin/hackathons?status=completed" ],
          [ "Archived", "/admin/hackathons?status=archived" ],
          [ "Reported hackathons", "/admin/reports" ]
        ]
      },
      {
        title: "Participation",
        items: [
          [ "Registrations", "/admin/registrations" ],
          [ "Teams", "/admin/teams" ],
          [ "Projects", "/admin/projects" ],
          [ "Projects & submissions", "/admin/submissions" ],
          [ "Submission reports", "/admin/moderation/flagged-submissions" ]
        ]
      },
      {
        title: "Judging",
        items: [
          [ "Judge applications", "/admin/judging/applications" ],
          [ "Judge assignments", "/admin/judging/assignments" ],
          [ "Review monitoring", "/admin/judging/reviews" ],
          [ "Flagged submissions", "/admin/moderation/flagged-submissions" ],
          [ "Revision requests", "/admin/judging/revisions" ]
        ]
      },
      {
        title: "Moderation & trust",
        items: [
          [ "Reports & complaints", "/admin/reports" ],
          [ "Content moderation", "/admin/moderation/content" ],
          [ "User violations", "/admin/moderation/violations" ],
          [ "Intellectual property reports", "/admin/moderation/ip-reports" ],
          [ "Security reports", "/admin/security/reports" ],
          [ "Moderation history", "/admin/moderation/history" ]
        ]
      },
      {
        title: "Content management",
        items: [
          [ "Content center", "/admin/content" ],
          [ "Homepage content", "/admin/content/homepage" ],
          [ "News & articles", "/admin/content/articles" ],
          [ "Learning content", "/admin/content/learning" ],
          [ "Careers", "/admin/content/careers" ],
          [ "Bounties", "/admin/content/bounties" ],
          [ "FAQ", "/admin/content/faq" ],
          [ "Help center", "/admin/content/help-center" ],
          [ "Legal documents", "/admin/content/legal" ]
        ]
      },
      {
        title: "Analytics & reports",
        items: [
          [ "Platform analytics", "/admin/analytics" ],
          [ "User analytics", "/admin/analytics/users" ],
          [ "Hackathon analytics", "/admin/analytics/hackathons" ],
          [ "Participation analytics", "/admin/analytics/participation" ],
          [ "Engagement", "/admin/analytics/engagement" ],
          [ "Financial reports", "/admin/analytics/financial" ],
          [ "Custom reports", "/admin/analytics/custom" ],
          [ "Reports center", "/admin/reports-center" ]
        ]
      },
      {
        title: "Communication & support",
        items: [
          [ "Notifications", "/admin/communications/notifications" ],
          [ "Announcements", "/admin/communications/announcements" ],
          [ "Contact inquiries", "/admin/support/contact-inquiries" ],
          [ "Support tickets", "/admin/support" ]
        ]
      },
      {
        title: "Security & system",
        items: [
          [ "Security overview", "/admin/security" ],
          [ "Audit logs", "/admin/audit-logs" ],
          [ "Active sessions", "/admin/security/sessions" ],
          [ "Login activity", "/admin/security/login-activity" ],
          [ "Access control", "/admin/settings/roles" ],
          [ "System health", "/admin/system/health" ],
          [ "Application errors", "/admin/system/errors" ]
        ]
      },
      {
        title: "Administration",
        items: [
          [ "My profile", "/admin/settings/profile" ],
          [ "Admin team", "/admin/team" ],
          [ "Roles & permissions", "/admin/settings/roles" ],
          [ "General settings", "/admin/settings/general" ],
          [ "Integrations", "/admin/settings/integrations" ],
          [ "Backup & recovery", "/admin/system/backups" ],
          [ "Account security", "/authentication/account/security" ]
        ]
      }
    ].freeze

    def admin_nav_active?(path)
      target_path, target_query = path.split("?", 2)
      request.path == target_path && (target_query.blank? || request.query_string == target_query)
    end

    def admin_status_class(status)
      case status.to_s
      when "active", "published", "completed", "approved", "resolved"
        "is-positive"
      when "pending", "pending_approval", "pending_verification", "draft", "under_review"
        "is-pending"
      when "suspended", "rejected", "deactivated", "failed", "flagged"
        "is-negative"
      else
        "is-neutral"
      end
    end

    def admin_date(value, format: "%b %-d, %Y")
      value.present? ? value.in_time_zone.strftime(format) : "Not recorded"
    end

    def admin_initials(name, email = nil)
      value = name.to_s.split.first(2).map { |part| part.first }.join
      value.presence || email.to_s.first&.upcase || "A"
    end
  end
end
