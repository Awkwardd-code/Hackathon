class SubmissionDeadlineReminderJob < ApplicationJob
  def self.schedule(registration)
    deadline = registration.hackathon&.submission_deadline
    return unless registration.status == "confirmed" && deadline&.future?

    reminder_at = [ deadline - 24.hours, Time.current ].max
    set(wait_until: reminder_at).perform_later(registration.id.to_s, deadline.to_i)
  end

  def perform(registration_id, deadline_timestamp)
    return unless BSON::ObjectId.legal?(registration_id)

    registration = Registration.where(id: registration_id, status: "confirmed").first
    return unless registration

    deadline = registration.hackathon&.submission_deadline
    return unless deadline && deadline.to_i == deadline_timestamp.to_i && deadline.future?

    NotificationService.notify(
      user: registration.user,
      type: "submission_deadline_approaching",
      title: "Submission deadline approaching",
      body: "Submit your project for #{registration.hackathon.title} by #{deadline.to_fs(:long)}.",
      record: registration,
      action_url: "/participant/projects/new?hackathon_id=#{registration.hackathon_id}",
      deduplication_key: "submission-deadline:#{registration.id}:#{deadline.to_i}"
    )
  end
end
