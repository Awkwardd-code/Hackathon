module Participant
  module WorkspaceHelper
    def participant_external_url(value)
      uri = URI.parse(value.to_s)
      return unless %w[http https].include?(uri.scheme) && uri.host.present? && uri.userinfo.blank?

      uri.to_s
    rescue URI::InvalidURIError
      nil
    end

    def participant_nav_active?(path)
      path == dashboard_root_path ? request.path == path : request.path == path || request.path.start_with?("#{path}/")
    end

    def activity_title(record)
      case record
      when AuthenticationAuditLog
        record.event_type.to_s.humanize
      when TeamMember
        "Joined #{record.team&.name || "a team"}"
      when Submission
        "#{record.status.to_s.humanize} · #{record.title}"
      when ParticipantActivity, TeamActivity
        record.action.to_s.humanize
      when Project
        "Project #{record.title} updated"
      else
        "Workspace activity"
      end
    end

    def activity_tone(record)
      case record
      when AuthenticationAuditLog then "violet"
      when TeamMember then "blue"
      when Submission, Project then "coral"
      when ParticipantActivity, TeamActivity then "blue"
      else "green"
      end
    end
  end
end
