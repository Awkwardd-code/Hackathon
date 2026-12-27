class MediaAccessService
  def self.allowed?(asset:, user:)
    return false unless asset&.persisted? && user&.id
    if asset.user_id == user.id && asset.purpose == "registration_document"
      return true
    elsif asset.user_id == user.id && !%w[project_document].include?(asset.purpose)
      return true
    end

    project_media_access?(asset:, user:) ||
      registration_media_access?(asset:, user:) ||
      team_logo_access?(asset:, user:)
  end

  def self.project_media_access?(asset:, user:)
    projects = Project.any_of(
      { cover_media_id: asset.id },
      { :image_media_ids.in => [ asset.id ] },
      { :document_media_ids.in => [ asset.id ] }
    ).to_a
    projects.any? do |project|
      next true if organization_access?(project.hackathon, user)
      next true if project.team_id && TeamMember.where(team_id: project.team_id, user_id: user.id, status: "active").exists?

      project.team_id.nil? && project.owner_id == user.id
    end
  end
  private_class_method :project_media_access?

  def self.registration_media_access?(asset:, user:)
    registrations = Registration.where(:document_media_ids.in => [ asset.id ]).to_a
    registrations.any? do |registration|
      registration.user_id == user.id || organization_access?(registration.hackathon, user)
    end
  end
  private_class_method :registration_media_access?

  def self.team_logo_access?(asset:, user:)
    return false unless asset.purpose == "team_logo"

    Team.where(logo_media_id: asset.id).any? do |team|
      team.leader_id == user.id ||
        TeamMember.where(team_id: team.id, user_id: user.id, status: "active").exists?
    end
  end
  private_class_method :team_logo_access?

  def self.organization_access?(hackathon, user)
    return false unless %w[organization administrator].include?(user.role)

    Organization.for_user(user).where(id: hackathon.organization_id).exists?
  end
  private_class_method :organization_access?
end
