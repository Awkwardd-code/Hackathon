class Hackathon
  include ApplicationModel

  STATUSES = %w[draft pending_approval changes_requested approved rejected published cancelled archived].freeze
  PARTICIPATION_MODES = %w[teams individuals teams_or_individuals].freeze
  TRANSITIONS = {
    "draft" => %w[pending_approval],
    "changes_requested" => %w[pending_approval],
    "pending_approval" => %w[approved changes_requested rejected],
    "approved" => %w[published],
    "published" => %w[cancelled archived]
  }.freeze

  field :title, type: String
  field :slug, type: String
  field :client_draft_token, type: String
  field :description, type: String
  field :category, type: String
  field :website_url, type: String
  field :mode, type: String
  field :status, type: String, default: "draft"
  field :starts_at, type: Time
  field :ends_at, type: Time
  field :registration_opens_at, type: Time
  field :registration_closes_at, type: Time
  field :submission_deadline, type: Time
  field :judging_starts_at, type: Time
  field :judging_deadline, type: Time
  field :results_at, type: Time
  field :published_at, type: Time
  field :featured, type: Mongoid::Boolean, default: false
  field :is_demo, type: Mongoid::Boolean, default: false
  field :participant_registration_count, type: Integer, default: 0
  field :team_count, type: Integer, default: 0
  field :short_description, type: String
  field :cover_image_url, type: String
  field :logo_image_url, type: String
  field :thumbnail_image_url, type: String
  field :cover_media_id, type: BSON::ObjectId
  field :logo_media_id, type: BSON::ObjectId
  field :thumbnail_media_id, type: BSON::ObjectId
  field :theme, type: String
  field :language, type: String
  field :country, type: String
  field :city, type: String
  field :timezone, type: String
  field :venue, type: String
  field :event_url, type: String
  field :participation_settings, type: Hash, default: -> { {} }
  field :submission_settings, type: Hash, default: -> { {} }
  field :judging_settings, type: Hash, default: -> { {} }
  field :awards, type: Array, default: -> { [] }
  field :sponsors, type: Array, default: -> { [] }
  field :faqs, type: Array, default: -> { [] }
  field :additional_information, type: Hash, default: -> { {} }
  field :moderation_note, type: String
  field :tags, type: Array, default: -> { [] }

  belongs_to :organization
  has_many :teams
  has_many :registrations
  has_many :problem_statements
  has_many :announcements
  has_many :event_schedules

  validates :title, presence: true, unless: -> { status == "draft" }
  validates :title, length: { maximum: 120 }
  validates :short_description, length: { maximum: 240 }, allow_blank: true
  validates :slug, uniqueness: true, allow_blank: true
  validates :client_draft_token, uniqueness: { scope: :organization_id }, allow_blank: true
  validates :status, inclusion: { in: STATUSES }
  validates :mode, inclusion: { in: %w[online in-person hybrid offline] }, allow_blank: true
  validate :validate_schedule
  validate :validate_participation
  validate :validate_judging_weights
  validate :validate_timezone
  validate :validate_awards
  before_validation :suggest_slug

  index({ organization_id: 1, status: 1 })
  index({ slug: 1 }, { unique: true })
  index(
    { organization_id: 1, client_draft_token: 1 },
    { unique: true, partial_filter_expression: { client_draft_token: { "$type" => "string" } } }
  )

  def self.publicly_visible
    approved_organization_ids = Organization.where(status: "approved").pluck(:id)
    where(
      status: "published",
      is_demo: { "$ne" => true },
      :published_at.ne => nil,
      :published_at.lte => Time.current,
      :organization_id.in => approved_organization_ids
    )
  end

  def transition_to!(target, actor:, note: nil)
    errors.clear
    target = target.to_s
    unless persisted?
      errors.add(:base, "must be saved before it can change status")
      return false
    end
    unless TRANSITIONS.fetch(status, []).include?(target)
      errors.add(:status, "cannot transition from #{status} to #{target}")
      return false
    end

    if %w[pending_approval published].include?(target)
      missing = finalization_errors
      unless missing.empty?
        missing.each { |message| errors.add(:base, message) }
        return false
      end
    end

    previous_status = status
    previous_published_at = published_at
    previous_note = moderation_note
    self.status = target
    self.moderation_note = note if note.present?
    self.published_at = Time.current if target == "published"
    unless valid?
      self.status = previous_status
      self.published_at = previous_published_at
      self.moderation_note = previous_note
      return false
    end
    changes = { status: target, updated_at: Time.current }
    changes[:moderation_note] = note if note.present?
    changes[:published_at] = published_at if target == "published"
    updated = self.class.where(id: id, status: previous_status).update_all(changes)
    unless updated == 1
      errors.add(:status, "changed before this decision could be saved; reload and try again")
      self.status = previous_status
      self.published_at = previous_published_at
      self.moderation_note = previous_note
      return false
    end
    reload
    HackathonModerationLog.create!(
      hackathon: self,
      actor: actor,
      from_status: previous_status,
      to_status: target,
      note: note
    )
    notify_organization(target)
    true
  end

  def finalization_errors
    missing = []
    missing << "title is required" if title.blank?
    missing << "short description is required" if short_description.blank?
    missing << "description is required" if description.blank?
    missing << "category is required" if category.blank?
    missing << "event start and end dates are required" if starts_at.blank? || ends_at.blank?
    missing << "registration opening and deadline are required" if registration_opens_at.blank? || registration_closes_at.blank?
    missing << "submission deadline is required" if submission_deadline.blank?
    missing << "judging start and deadline are required" if judging_starts_at.blank? || judging_deadline.blank?
    missing << "results announcement time is required" if results_at.blank?
    missing << "event format is required" if mode.blank?
    missing << "participation mode is required" if participation_settings["mode"].blank?
    raw_criteria = Array(judging_settings["criteria"])
    criteria = raw_criteria.select { |criterion| criterion.is_a?(Hash) }
    missing << "at least one judging criterion is required" if criteria.empty?
    missing << "judging criteria must be valid" if criteria.length != raw_criteria.length
    missing << "judging criteria must have names" if criteria.any? { |criterion| criterion["name"].blank? }
    missing << "all judging criteria must have weights" if criteria.any? { |criterion| criterion["weight"].blank? }
    weights = criteria.filter_map { |criterion| Float(criterion["weight"], exception: false) }
    missing << "judging criterion weights must be valid numbers" if weights.length != criteria.length
    invalid_weights = weights.any? { |weight| !weight.finite? || weight <= 0 || weight > 100 }
    missing << "judging criterion weights must be between 0 and 100" if invalid_weights
    if weights.length == criteria.length && !invalid_weights && weights.sum.round(2) != 100
      missing << "judging criterion weights must total 100"
    end
    missing << "an in-person venue is required" if %w[in-person offline hybrid].include?(mode) && venue.blank? && city.blank?
    missing << "an online event URL is required" if %w[online hybrid].include?(mode) && event_url.blank?
    missing
  end

  def public?
    status == "published" && !is_demo? && published_at.present? && published_at <= Time.current
  end

  def registration_status(at: Time.current)
    return "past" if ends_at && ends_at < at
    return "soon" if registration_opens_at && registration_opens_at > at
    return "open" if registration_opens_at && (registration_closes_at.nil? || registration_closes_at >= at)
    return "closed" if registration_closes_at && registration_closes_at < at

    "not_tracked"
  end

  def reserve_capacity!(counter:, limit: nil)
    return false unless persisted? && %w[participant_registration_count team_count].include?(counter.to_s)

    ensure_capacity_counter!(counter.to_s)
    filter = {
      "_id" => id,
      "status" => "published",
      "is_demo" => { "$ne" => true },
      "published_at" => { "$lte" => Time.current },
      "registration_opens_at" => { "$lte" => Time.current },
      "registration_closes_at" => { "$gte" => Time.current }
    }
    if limit
      filter["$or"] = [
        { counter.to_s => { "$exists" => false } },
        { counter.to_s => { "$lt" => limit.to_i } }
      ]
    end
    self.class.collection.find_one_and_update(
      filter,
      { "$inc" => { counter.to_s => 1 } },
      return_document: :after
    ).present?
  end

  def release_capacity!(counter:)
    return false unless persisted? && %w[participant_registration_count team_count].include?(counter.to_s)

    self.class.collection.update_one(
      { "_id" => id, counter.to_s => { "$gt" => 0 } },
      { "$inc" => { counter.to_s => -1 } }
    ).modified_count == 1
  end

  private

  def ensure_capacity_counter!(counter)
    current = self.class.collection.find({ "_id" => id }, projection: { counter => 1 }).first
    return if current&.key?(counter)

    count = if counter == "participant_registration_count"
      Registration.where(hackathon_id: id, :status.in => %w[pending confirmed]).count
    else
      Team.where(hackathon_id: id).where(:status.ne => "archived").count
    end
    self.class.collection.update_one(
      { "_id" => id, counter => { "$exists" => false } },
      { "$set" => { counter => count } }
    )
  end

  def suggest_slug
    if title.blank?
      self.slug ||= "draft-#{id}"
      return
    end
    return if slug.present? && !slug.start_with?("draft-")

    base = title.parameterize.presence || "hackathon"
    candidate = base
    suffix = 2
    while self.class.where(slug: candidate).where(:id.ne => id).exists?
      candidate = "#{base}-#{suffix}"
      suffix += 1
    end
    self.slug = candidate
  end

  def validate_schedule
    compare_dates(:registration_opens_at, :registration_closes_at, "must be after the opening time")
    compare_dates(:starts_at, :ends_at, "must be after the start time")
    compare_dates(:registration_closes_at, :starts_at, "must be before the event starts")
    compare_dates(:ends_at, :submission_deadline, "must not be after the event ends")
    compare_dates(:submission_deadline, :judging_starts_at, "must be after the submission deadline")
    compare_dates(:ends_at, :judging_starts_at, "must be after the event ends")
    compare_dates(:judging_starts_at, :judging_deadline, "must be after judging starts")
    compare_dates(:judging_deadline, :results_at, "must not be after results are announced")
  end

  def compare_dates(first_name, second_name, message)
    first = public_send(first_name)
    second = public_send(second_name)
    errors.add(second_name, message) if first && second && second <= first
  end

  def validate_participation
    mode = participation_settings["mode"]
    return if mode.blank?
    unless PARTICIPATION_MODES.include?(mode)
      errors.add(:participation_settings, "has an unsupported participation mode")
      return
    end

    minimum = participation_settings["minimum_team_size"].to_i
    maximum = participation_settings["maximum_team_size"].to_i
    if mode != "individuals" && (minimum < 1 || maximum < minimum)
      errors.add(:participation_settings, "must have valid minimum and maximum team sizes")
    end
  end

  def validate_judging_weights
    return if %w[draft changes_requested].include?(status)

    criteria = Array(judging_settings["criteria"]).select { |criterion| criterion.is_a?(Hash) }
    weights = criteria.filter_map { |criterion| Float(criterion["weight"], exception: false) }
    return if criteria.empty? && Array(judging_settings["criteria"]).empty?

    if criteria.length != Array(judging_settings["criteria"]).length ||
        criteria.any? { |criterion| criterion["name"].blank? } ||
        weights.length != criteria.length ||
        weights.any? { |weight| !weight.finite? || weight <= 0 || weight > 100 }
      errors.add(:judging_settings, "criteria must have names and valid weights between 0 and 100")
    elsif weights.sum.round(2) != 100
      errors.add(:judging_settings, "criterion weights must total 100")
    end
  end

  def validate_timezone
    errors.add(:timezone, "is not a recognized time zone") if timezone.present? && ActiveSupport::TimeZone[timezone].nil?
  end

  def validate_awards
    Array(awards).each do |award|
      amount = award["amount"] if award.respond_to?(:[])
      next if amount.blank?

      errors.add(:awards, "prize amounts must be non-negative numbers") unless Float(amount, exception: false)&.then { |value| value >= 0 }
    end
  end

  def notify_organization(target)
    recipient = organization&.owner
    return unless recipient

    NotificationService.notify(
      user: recipient,
      type: "hackathon_#{target}",
      title: "Hackathon #{target.humanize.downcase}",
      body: "#{title} is now #{target.humanize.downcase}.",
      record: self,
      action_url: "/organization/hackathons/#{id}"
    )
  end
end
