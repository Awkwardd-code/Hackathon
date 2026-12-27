class SubmissionService
  Result = Struct.new(:success, :code, :submission, :errors, keyword_init: true) do
    def success?
      success
    end

    def self.success(submission:, code: :submitted)
      new(success: true, code:, submission:, errors: [])
    end

    def self.failure(code:, errors: [])
      new(success: false, code:, submission: nil, errors:)
    end
  end

  def self.submit(user:, project:)
    new(user:, project:).submit
  end

  def self.resubmit(user:, project:)
    new(user:, project:).submit(resubmission: true)
  end

  def self.withdraw(user:, submission:)
    new(user:, project: submission.project).withdraw(submission:)
  end

  def self.request_revision(actor:, submission:, reason:, deadline:)
    new(user: actor, project: submission.project).request_revision(submission:, reason:, deadline:)
  end

  def initialize(user:, project:)
    @user = user
    @project = project
    @hackathon = project&.hackathon
  end

  def submit(resubmission: false)
    return failure(:project_unavailable) unless @project && @hackathon
    return failure(:forbidden) unless may_submit?
    return failure(:registration_required) unless confirmed_registration?
    return failure(:event_unavailable) unless @hackathon&.public? && @hackathon.organization&.status == "approved"

    now = Time.current
    latest = @project.submissions.order_by(version: :desc).first
    if resubmission
      return failure(:revision_not_requested) unless latest&.status == "revision_requested"
      return failure(:revision_deadline_passed) if latest.revision_deadline.nil? || latest.revision_deadline < now
    else
      return failure(:already_submitted) if latest
      return failure(:submission_deadline_missing) unless @hackathon.submission_deadline
      return failure(:submission_deadline_passed) if @hackathon.submission_deadline < now
    end

    errors = submission_errors
    return Result.failure(code: :invalid_submission, errors:) if errors.any?

    submission = Submission.create!(
      project: @project,
      hackathon: @hackathon,
      team: @project.team,
      participant: @user,
      version: latest ? latest.version + 1 : 1,
      title: @project.title,
      description: @project.description,
      repository_url: @project.repository_url,
      demo_url: @project.demo_url,
      presentation_url: @project.presentation_url,
      file_media_ids: project_media_ids,
      snapshot: submission_snapshot(now),
      previous_submission_id: latest&.id,
      status: resubmission ? "resubmitted" : "submitted",
      submitted_at: now
    )
    @project.update!(status: "submitted")
    ParticipantActivityService.record(
      user: @user,
      action: resubmission ? "submission_resubmitted" : "submission_created",
      related: submission,
      team: @project.team
    )
    notify_participants(submission)
    notify_organization(submission)
    Result.success(submission:, code: resubmission ? :resubmitted : :submitted)
  rescue Mongoid::Errors::Validations => error
    Result.failure(code: :invalid_submission, errors: error.document.errors.full_messages)
  rescue Mongo::Error::OperationFailure => error
    raise unless error.code == 11_000

    failure(:submission_conflict)
  end

  def withdraw(submission:)
    return failure(:project_unavailable) unless @project && @hackathon
    return failure(:forbidden) unless submission.project_id == @project.id && may_submit?
    return failure(:invalid_status) unless %w[submitted resubmitted revision_requested].include?(submission.status)
    return failure(:deadline_passed) if @hackathon.submission_deadline && @hackathon.submission_deadline < Time.current

    updated = Submission.where(id: submission.id, status: submission.status)
      .update_all(status: "withdrawn", updated_at: Time.current)
    return failure(:submission_conflict) unless updated == 1

    submission.reload
    ParticipantActivityService.record(user: @user, action: "submission_withdrawn", related: submission, team: @project.team)
    notify_participants(submission, "submission-withdrawn:#{submission.id}", "submission_withdrawn", "Submission withdrawn")
    Result.success(submission:, code: :withdrawn)
  end

  def request_revision(submission:, reason:, deadline:)
    @hackathon = submission.hackathon
    return failure(:forbidden) unless authorized_reviewer?
    return failure(:invalid_status) unless %w[submitted resubmitted under_review accepted_for_evaluation].include?(submission.status)

    note = reason.to_s.strip
    due = deadline.is_a?(Time) ? deadline : Time.zone.parse(deadline.to_s)
    return failure(:revision_reason_required) if note.blank? || note.length > 2_000
    return failure(:revision_deadline_required) unless due && due > Time.current

    updated = Submission.where(id: submission.id, status: submission.status).update_all(
      status: "revision_requested",
      revision_reason: note,
      revision_deadline: due,
      updated_at: Time.current
    )
    return failure(:submission_conflict) unless updated == 1

    submission.reload
    recipients_for(submission).each do |recipient|
      NotificationService.notify(
        user: recipient,
        type: "submission_revision_requested",
        title: "Revision requested",
        body: note,
        record: submission,
        action_url: "/participant/submissions/#{submission.id}",
        deduplication_key: "submission-revision-request:#{submission.id}:#{due.to_i}:#{recipient.id}"
      )
      RevisionDeadlineReminderJob.schedule(submission:, recipient:)
    end
    ParticipantActivityService.record(user: @user, action: "submission_revision_requested", related: submission, team: @project.team)
    Result.success(submission:, code: :revision_requested)
  rescue ArgumentError
    failure(:invalid_revision_deadline)
  end

  private

  def may_submit?
    return @project.owner_id == @user.id unless @project.team_id

    TeamMember.where(
      team_id: @project.team_id,
      user_id: @user.id,
      status: "active",
      role: "leader"
    ).exists? && @project.team&.leader_id == @user.id
  end

  def confirmed_registration?
    Registration.where(
      hackathon_id: @hackathon.id,
      user_id: @user.id,
      team_id: @project.team_id,
      participation_type: @project.team_id ? "team" : "individual",
      status: "confirmed"
    ).exists?
  end

  def submission_errors
    settings = @hackathon.submission_settings || {}
    errors = []
    errors << "A project title is required." if @project.title.blank?
    errors << "A project description is required." if @project.description.blank?
    errors << "A source repository URL is required." if settings["repository_required"] && @project.repository_url.blank?
    errors << "A live demo URL is required." if settings["demo_required"] && @project.demo_url.blank?
    required_documents = Array(settings["required_documents"]).length
    errors << "Upload all required project documents." if required_documents.positive? && @project.document_media_ids.length < required_documents
    errors << "Project media is no longer available to this account." unless project_media_accessible?
    errors
  end

  def project_media_ids
    [ @project.cover_media_id, *@project.image_media_ids, *@project.document_media_ids ].compact.uniq
  end

  def project_media_accessible?
    project_media_ids.all? do |id|
      asset = MediaAsset.where(id: id).first
      asset && MediaAccessService.allowed?(asset:, user: @user)
    end
  end

  def submission_snapshot(now)
    {
      "project_id" => @project.id.to_s,
      "project_title" => @project.title,
      "short_description" => @project.short_description,
      "description" => @project.description,
      "problem_statement" => @project.problem_statement,
      "proposed_solution" => @project.proposed_solution,
      "innovation" => @project.innovation,
      "technical_implementation" => @project.technical_implementation,
      "technology_stack" => Array(@project.technology_stack),
      "target_audience" => @project.target_audience,
      "expected_impact" => @project.expected_impact,
      "repository_url" => @project.repository_url,
      "demo_url" => @project.demo_url,
      "presentation_url" => @project.presentation_url,
      "video_url" => @project.video_url,
      "file_media_ids" => project_media_ids.map(&:to_s),
      "submitted_by_id" => @user.id.to_s,
      "submitted_at" => now.iso8601
    }
  end

  def authorized_reviewer?
    return true if @user.role == "administrator"
    return false unless @user.role == "organization"

    Organization.for_user(@user).where(id: @hackathon.organization_id).to_a.any? do |organization|
      organization.can_manage?(@user)
    end
  end

  def recipients_for(submission)
    if submission.team
      TeamMember.where(team_id: submission.team_id, status: "active").map(&:user).compact.uniq(&:id)
    else
      [ submission.participant ].compact
    end
  end

  def notify_participants(submission, key = nil, type = nil, title = nil)
    recipients_for(submission).each do |recipient|
      NotificationService.notify(
        user: recipient,
        type: type || (submission.status == "resubmitted" ? "submission_resubmitted" : "submission_submitted"),
        title: title || (submission.status == "resubmitted" ? "Project resubmitted" : "Project submitted"),
        body: submission.title,
        record: submission,
        action_url: "/participant/submissions/#{submission.id}",
        deduplication_key: key || "submission-#{submission.status}:#{submission.id}:#{recipient.id}"
      )
    end
  end

  def notify_organization(submission)
    organization = @hackathon.organization
    return unless organization&.owner

    NotificationService.notify(
      user: organization.owner,
      type: "submission_received",
      title: "New project submission",
      body: submission.title,
      record: submission,
      action_url: "/organization/submissions",
      deduplication_key: "submission-received:#{submission.id}"
    )
  end

  def failure(code, errors = nil)
    Result.failure(code:, errors: errors || [ code.to_s.humanize ])
  end
end
