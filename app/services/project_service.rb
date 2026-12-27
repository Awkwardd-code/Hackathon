class ProjectService
  Result = Struct.new(:success, :code, :project, :errors, keyword_init: true) do
    def success?
      success
    end

    def self.success(project:, code: :ok)
      new(success: true, code:, project:, errors: [])
    end

    def self.failure(code:, errors: [])
      new(success: false, code:, project: nil, errors:)
    end
  end

  ATTRIBUTES = %w[
    title short_description description problem_statement proposed_solution innovation
    technical_implementation technology_stack target_audience expected_impact repository_url
    demo_url presentation_url video_url
  ].freeze

  def self.create(user:, hackathon:, team:, attributes:)
    new(user:).create(hackathon:, team:, attributes:)
  end

  def self.update(user:, project:, attributes:)
    new(user:).update(project:, attributes:)
  end

  def self.destroy(user:, project:)
    new(user:).destroy(project:)
  end

  def initialize(user:)
    @user = user
  end

  def create(hackathon:, team:, attributes:)
    return failure(:event_unavailable) unless hackathon.public? && hackathon.organization&.status == "approved"
    return failure(:registration_required) unless confirmed_registration?(hackathon, team)
    return failure(:team_membership_required) if team && !active_team_member?(team)
    return failure(:project_exists) if existing_project?(hackathon, team)

    values = permitted_values(attributes)
    media = resolve_media(attributes)
    return failure(:invalid_media) unless media

    project = Project.new(values.merge(
      owner: @user,
      hackathon:,
      team:,
      cover_media_id: media[:cover]&.id,
      image_media_ids: media[:images].map(&:id),
      document_media_ids: media[:documents].map(&:id),
      status: "draft"
    ))
    return failure(:invalid_project, project.errors.full_messages) unless project.save

    ParticipantActivityService.record(user: @user, action: "project_created", related: project, team:)
    notify_project(project, "project-created:#{project.id}", "project_created", "Project draft created")
    Result.success(project:, code: :created)
  rescue Mongoid::Errors::Validations => error
    Result.failure(code: :invalid_project, errors: error.document.errors.full_messages)
  rescue Mongo::Error::OperationFailure => error
    raise unless error.code == 11_000

    failure(:project_exists)
  end

  def update(project:, attributes:)
    return failure(:forbidden) unless may_edit?(project)
    return failure(:archived) if project.status == "archived"

    values = permitted_values(attributes)
    media = resolve_media(attributes, existing: project)
    return failure(:invalid_media) unless media

    project.assign_attributes(values)
    project.cover_media_id = media[:cover]&.id if media.key?(:cover)
    project.image_media_ids = media[:images].map(&:id) if media.key?(:images)
    project.document_media_ids = media[:documents].map(&:id) if media.key?(:documents)
    return failure(:invalid_project, project.errors.full_messages) unless project.save

    ParticipantActivityService.record(user: @user, action: "project_updated", related: project, team: project.team)
    notify_project(project, "project-updated:#{project.id}:#{project.updated_at.to_i}", "project_updated", "Project updated")
    Result.success(project:, code: :updated)
  rescue Mongoid::Errors::Validations => error
    Result.failure(code: :invalid_project, errors: error.document.errors.full_messages)
  end

  def destroy(project:)
    return failure(:forbidden) unless may_manage?(project)
    return failure(:submitted) if project.submissions.exists?

    ParticipantActivityService.record(user: @user, action: "project_deleted", related: project, team: project.team)
    project.destroy!
    Result.success(project:, code: :deleted)
  end

  private

  def permitted_values(attributes)
    data = attributes.to_h.deep_stringify_keys
    ATTRIBUTES.each_with_object({}) do |key, values|
      next unless data.key?(key)

      values[key.to_sym] = if key == "technology_stack"
        Array(data[key]).flat_map { |value| value.to_s.split(/[,\n]/) }.map(&:strip).reject(&:blank?).uniq.first(30)
      else
        data[key].to_s.strip.first(key == "description" || key == "technical_implementation" ? 20_000 : 2_000)
      end
    end
  end

  def resolve_media(attributes, existing: nil)
    data = attributes.to_h.deep_stringify_keys
    output = {}
    if data.key?("cover_media_id")
      output[:cover] = find_project_media(data["cover_media_id"], "project_cover", existing)
      return false if data["cover_media_id"].present? && !output[:cover]
    elsif existing
      output[:cover] = existing.cover_media_id && find_project_media(existing.cover_media_id, "project_cover", existing)
    end

    %w[image_media_ids document_media_ids].each do |key|
      next unless data.key?(key)

      purpose = key == "image_media_ids" ? "project_image" : "project_document"
      ids = Array(data[key]).map(&:to_s).reject(&:blank?)
      return false if ids.any? { |id| !BSON::ObjectId.legal?(id) }

      assets = ids.uniq.map { |id| find_project_media(id, purpose, existing) }
      return false if assets.any?(&:nil?)

      output[key == "image_media_ids" ? :images : :documents] = assets
    end
    output
  end

  def find_owned_media(id, purpose)
    return if id.blank? || !BSON::ObjectId.legal?(id.to_s)

    MediaAsset.where(id:, user_id: @user.id, purpose:).first
  end

  def find_project_media(id, purpose, project)
    asset = find_owned_media(id, purpose)
    return asset if asset
    return unless project && BSON::ObjectId.legal?(id.to_s)

    linked_ids = [ project.cover_media_id, *project.image_media_ids, *project.document_media_ids ].compact
    return unless linked_ids.any? { |linked_id| linked_id.to_s == id.to_s }

    asset = MediaAsset.where(id:, purpose:).first
    asset if asset && MediaAccessService.allowed?(asset:, user: @user)
  end

  def confirmed_registration?(hackathon, team)
    criteria = Registration.where(user_id: @user.id, hackathon_id: hackathon.id, status: "confirmed")
    team ? criteria.where(team_id: team.id, participation_type: "team").exists? :
      criteria.where(team_id: nil, participation_type: "individual").exists?
  end

  def existing_project?(hackathon, team)
    scope = Project.where(hackathon_id: hackathon.id)
    team ? scope.where(team_id: team.id).exists? : scope.where(owner_id: @user.id, team_id: nil).exists?
  end

  def active_team_member?(team)
    TeamMember.where(team_id: team.id, user_id: @user.id, status: "active").exists?
  end

  def may_edit?(project)
    return project.owner_id == @user.id unless project.team_id

    active_team_member?(project.team)
  end

  def may_manage?(project)
    project.team_id ? project.team.leader_id == @user.id : project.owner_id == @user.id
  end

  def notify_project(project, key, type, title)
    NotificationService.notify(
      user: @user,
      type:,
      title:,
      body: project.title,
      record: project,
      action_url: "/participant/projects/#{project.id}",
      deduplication_key: key
    )
  end

  def failure(code, errors = nil)
    Result.failure(code:, errors: errors || [ code.to_s.humanize ])
  end
end
