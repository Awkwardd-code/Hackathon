class HackathonEligibilityService
  def self.call(user:, hackathon:, participation_type:, team: nil, team_setup: false, require_minimum_team_size: true)
    new(user:, hackathon:, participation_type:, team:, team_setup:, require_minimum_team_size:).call
  end

  def initialize(user:, hackathon:, participation_type:, team:, team_setup:, require_minimum_team_size:)
    @user = user
    @hackathon = hackathon
    @participation_type = participation_type.to_s
    @team = team
    @team_setup = team_setup
    @require_minimum_team_size = require_minimum_team_size
  end

  def call
    return failure(:participant_required) unless active_participant?
    return failure(:event_unavailable) unless publicly_available?
    return failure(:registration_not_open) if @hackathon.registration_opens_at && @hackathon.registration_opens_at > Time.current
    return failure(:registration_closed) if @hackathon.registration_closes_at.nil? || @hackathon.registration_closes_at < Time.current
    return failure(:invalid_participation_type) unless Registration::PARTICIPATION_TYPES.include?(@participation_type)
    return failure(:participation_not_allowed) unless participation_allowed?
    return failure(:already_registered) if Registration.where(user_id: @user.id, hackathon_id: @hackathon.id).exists?
    return failure(:invalid_team) unless valid_team?
    return failure(:team_below_minimum) if @team && @require_minimum_team_size && team_member_count < minimum_team_size
    return failure(:capacity_reached) if participant_capacity_reached? && !waitlist_enabled?

    Authentication::ServiceResult.success(value: { waitlisted: participant_capacity_reached? }, code: :eligible)
  end

  private

  def active_participant?
    @user&.role == "participant" &&
      @user.authenticated_status? &&
      @user.account_status == "active"
  end

  def publicly_available?
    organization = @hackathon.organization
    @hackathon.public? && organization&.status == "approved"
  end

  def participation_allowed?
    configured_mode = @hackathon.participation_settings["mode"]
    case configured_mode
    when "teams" then @participation_type == "team"
    when "individuals" then @participation_type == "individual"
    when "teams_or_individuals" then true
    else false
    end
  end

  def valid_team?
    return @team.nil? if @participation_type == "individual"
    return true if @team.nil? && @team_setup
    return false unless @team && @team.hackathon_id == @hackathon.id

    TeamMember.where(team_id: @team.id, user_id: @user.id, status: "active").exists?
  end

  def team_member_count
    TeamMember.where(team_id: @team.id, status: "active").count
  end

  def minimum_team_size
    @hackathon.participation_settings["minimum_team_size"].to_i.clamp(1, 100)
  end

  def participant_capacity_reached?
    limit = @hackathon.participation_settings["participant_limit"].to_i
    limit.positive? && @hackathon.participant_registration_count.to_i >= limit
  end

  def waitlist_enabled?
    ActiveModel::Type::Boolean.new.cast(@hackathon.participation_settings["waitlist_enabled"])
  end

  def failure(code)
    Authentication::ServiceResult.failure(code:)
  end
end
