class HackathonRegistrationService
  Result = Struct.new(:success, :code, :registration, :errors, keyword_init: true) do
    def success?
      success
    end

    def self.success(registration:, code: :registered)
      new(success: true, code:, registration:, errors: [])
    end

    def self.failure(code:, errors: [])
      new(success: false, code:, registration: nil, errors:)
    end
  end

  def self.call(user:, hackathon:, attributes:, team: nil)
    new(user:, hackathon:, attributes:, team:).call
  end

  def initialize(user:, hackathon:, attributes:, team:)
    @user = user
    @hackathon = hackathon
    @attributes = attributes.to_h.deep_stringify_keys
    @team = team
  end

  def call
    eligibility = HackathonEligibilityService.call(
      user: @user,
      hackathon: @hackathon,
      participation_type: @attributes["participation_type"],
      team: @team
    )
    return failure(eligibility.code) unless eligibility.success?

    errors = registration_errors
    return Result.failure(code: :invalid_registration, errors:) if errors.any?

    limit = positive_limit(@hackathon.participation_settings["participant_limit"])
    reserved = @hackathon.reserve_capacity!(counter: "participant_registration_count", limit:)
    return failure(:capacity_reached) unless reserved || waitlist_enabled?

    registration = Registration.create!(
      user: @user,
      hackathon: @hackathon,
      team: @team,
      participation_type: @attributes["participation_type"],
      answers: registration_answers,
      document_media_ids: document_media_ids,
      terms_accepted_at: Time.current,
      eligibility_confirmed_at: eligibility_confirmation_required? ? Time.current : nil,
      status: reserved ? "confirmed" : "waitlisted"
    )
    record_success(registration)
    SubmissionDeadlineReminderJob.schedule(registration) if registration.status == "confirmed"
    Result.success(registration:, code: reserved ? :registered : :waitlisted)
  rescue Mongoid::Errors::Validations => error
    @hackathon.release_capacity!(counter: "participant_registration_count") if reserved
    Result.failure(code: :invalid_registration, errors: error.document.errors.full_messages)
  rescue Mongo::Error::OperationFailure => error
    raise unless error.code == 11_000

    @hackathon.release_capacity!(counter: "participant_registration_count") if reserved
    failure(:already_registered)
  end

  def self.withdraw(registration:, user:)
    return Result.failure(code: :not_owner, errors: [ "This registration does not belong to you." ]) unless registration.user_id == user.id
    return Result.failure(code: :invalid_status, errors: [ "This registration can no longer be withdrawn." ]) unless %w[pending confirmed waitlisted].include?(registration.status)

    previous_status = registration.status
    updated = Registration.where(id: registration.id, user_id: user.id, status: previous_status)
      .update_all(status: "withdrawn", updated_at: Time.current)
    return Result.failure(code: :conflict, errors: [ "The registration changed. Refresh and try again." ]) unless updated == 1

    if previous_status == "confirmed"
      promoted = promote_waitlisted(registration.hackathon)
      registration.hackathon.release_capacity!(counter: "participant_registration_count") unless promoted
    elsif previous_status == "pending"
      registration.hackathon.release_capacity!(counter: "participant_registration_count")
    end
    ParticipantActivityService.record(user:, action: "registration_withdrawn", related: registration)
    NotificationService.notify(
      user:,
      type: "registration_withdrawn",
      title: "Registration withdrawn",
      body: "Your registration for #{registration.hackathon.title} was withdrawn.",
      record: registration,
      action_url: "/dashboard/registrations",
      deduplication_key: "registration-withdrawn:#{registration.id}"
    )
    Result.success(registration:, code: :withdrawn)
  end

  def self.promote_waitlisted(hackathon)
    candidate = Registration.where(hackathon_id: hackathon.id, status: "waitlisted")
      .order_by(created_at: :asc).first
    return false unless candidate

    updated = Registration.where(id: candidate.id, status: "waitlisted")
      .update_all(status: "confirmed", updated_at: Time.current)
    return false unless updated == 1

    candidate.reload
    SubmissionDeadlineReminderJob.schedule(candidate)
    NotificationService.notify(
      user: candidate.user,
      type: "registration_confirmed",
      title: "A place opened up",
      body: "Your waitlisted registration for #{hackathon.title} is now confirmed.",
      record: candidate,
      action_url: "/dashboard/registrations",
      deduplication_key: "registration-promoted:#{candidate.id}"
    )
    true
  end
  private_class_method :promote_waitlisted

  private

  def registration_errors
    errors = []
    errors << "Accept the participation terms to register." unless ActiveModel::Type::Boolean.new.cast(@attributes["terms_accepted"])
    if eligibility_confirmation_required? && !ActiveModel::Type::Boolean.new.cast(@attributes["eligibility_confirmed"])
      errors << "Confirm that you meet the event eligibility requirements."
    end
    questions = Array(@hackathon.participation_settings["registration_questions"]).map(&:to_s)
    questions.each do |question|
      errors << "Answer the question: #{question}" if registration_answers[question].blank?
    end
    required_documents = Array(@hackathon.participation_settings["required_documents"])
    assets = requested_documents
    errors << "Upload all required registration documents." if required_documents.any? && assets.length < required_documents.length
    errors << "One or more registration documents are unavailable." unless owned_registration_documents?(assets)
    errors
  end

  def registration_answers
    raw = @attributes["answers"].is_a?(Hash) ? @attributes["answers"] : {}
    allowed = Array(@hackathon.participation_settings["registration_questions"]).map(&:to_s)
    raw.slice(*allowed).transform_values { |value| value.to_s.strip.first(2_000) }
  end

  def requested_documents
    Array(@attributes["document_media_ids"]).filter_map do |value|
      BSON::ObjectId.from_string(value.to_s) if BSON::ObjectId.legal?(value.to_s)
    end.uniq
  end

  def document_media_ids
    requested_documents
  end

  def owned_registration_documents?(ids)
    return true if ids.empty?

    MediaAsset.where(
      :id.in => ids,
      user_id: @user.id,
      purpose: "registration_document",
      resource_type: "raw"
    ).count == ids.length
  end

  def waitlist_enabled?
    ActiveModel::Type::Boolean.new.cast(@hackathon.participation_settings["waitlist_enabled"])
  end

  def eligibility_confirmation_required?
    @hackathon.participation_settings["eligibility"].present?
  end

  def positive_limit(value)
    integer = value.to_i
    integer.positive? ? integer : nil
  end

  def record_success(registration)
    ParticipantActivityService.record(user: @user, action: "registration_created", related: registration)
    NotificationService.notify(
      user: @user,
      type: registration.status == "waitlisted" ? "registration_waitlisted" : "registration_confirmed",
      title: registration.status == "waitlisted" ? "Added to the waitlist" : "Registration confirmed",
      body: "Your registration for #{@hackathon.title} is #{registration.status}.",
      record: registration,
      action_url: "/dashboard/registrations",
      deduplication_key: "registration-created:#{registration.id}"
    )
  end

  def failure(code)
    Result.failure(code:, errors: [ code.to_s.humanize ])
  end
end
