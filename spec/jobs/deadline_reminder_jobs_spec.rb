require "rails_helper"

RSpec.describe "participant deadline reminder jobs" do
  describe SubmissionDeadlineReminderJob do
    it "schedules a reminder for confirmed registrations using the event deadline" do
      deadline = 3.days.from_now
      registration = double(
        id: BSON::ObjectId.new,
        status: "confirmed",
        hackathon: double(submission_deadline: deadline)
      )
      enqueue_scope = double

      expect(described_class).to receive(:set).with(wait_until: deadline - 24.hours).and_return(enqueue_scope)
      expect(enqueue_scope).to receive(:perform_later).with(registration.id.to_s, deadline.to_i)

      described_class.schedule(registration)
    end
  end

  describe RevisionDeadlineReminderJob do
    it "schedules a reminder for the revision deadline and recipient" do
      deadline = 3.days.from_now
      submission = double(id: BSON::ObjectId.new, status: "revision_requested", revision_deadline: deadline)
      recipient = double(id: BSON::ObjectId.new)
      enqueue_scope = double

      expect(described_class).to receive(:set).with(wait_until: deadline - 24.hours).and_return(enqueue_scope)
      expect(enqueue_scope).to receive(:perform_later).with(submission.id.to_s, recipient.id.to_s, deadline.to_i)

      described_class.schedule(submission:, recipient:)
    end

    it "does not schedule a revision reminder without a requested revision" do
      submission = double(status: "submitted", revision_deadline: 3.days.from_now)
      recipient = double(id: BSON::ObjectId.new)

      expect(described_class).not_to receive(:set)

      described_class.schedule(submission:, recipient:)
    end
  end
end
