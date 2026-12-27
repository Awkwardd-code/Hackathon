class RevisionDeadlineReminderJob < ApplicationJob
  def self.schedule(submission:, recipient:)
    deadline = submission.revision_deadline
    return unless submission.status == "revision_requested" && deadline&.future?

    reminder_at = [ deadline - 24.hours, Time.current ].max
    set(wait_until: reminder_at).perform_later(submission.id.to_s, recipient.id.to_s, deadline.to_i)
  end

  def perform(submission_id, recipient_id, deadline_timestamp)
    return unless BSON::ObjectId.legal?(submission_id) && BSON::ObjectId.legal?(recipient_id)

    submission = Submission.where(id: submission_id, status: "revision_requested").first
    return unless submission

    deadline = submission.revision_deadline
    return unless deadline && deadline.to_i == deadline_timestamp.to_i && deadline.future?

    recipient = active_recipient(submission, recipient_id)
    return unless recipient

    NotificationService.notify(
      user: recipient,
      type: "submission_revision_deadline_approaching",
      title: "Revision deadline approaching",
      body: "Your requested changes for #{submission.title} are due #{deadline.to_fs(:long)}.",
      record: submission,
      action_url: "/participant/submissions/#{submission.id}",
      deduplication_key: "revision-deadline:#{submission.id}:#{deadline.to_i}:#{recipient.id}"
    )
  end

  private

  def active_recipient(submission, recipient_id)
    if submission.team_id
      membership = TeamMember.where(
        team_id: submission.team_id,
        user_id: recipient_id,
        status: "active"
      ).exists?
      User.where(id: recipient_id, role: "participant", account_status: "active").first if membership
    elsif submission.participant_id.to_s == recipient_id
      User.where(id: recipient_id, role: "participant", account_status: "active").first
    end
  end
end
