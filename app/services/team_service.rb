class TeamService
  Result = Struct.new(:success, :code, :record, :errors, keyword_init: true) do
    def success?
      success
    end

    def self.success(record:, code: :ok)
      new(success: true, code:, record:, errors: [])
    end

    def self.failure(code:, errors: [])
      new(success: false, code:, record: nil, errors:)
    end
  end

  def self.create(user:, hackathon:, attributes:)
    new(user:, hackathon:).create(attributes:)
  end

  def self.invite(user:, team:, participant_id: nil, email: nil)
    new(user:, hackathon: team.hackathon).invite(team:, participant_id:, email:)
  end

  def self.accept(user:, invitation:)
    new(user:, hackathon: invitation.hackathon).respond(invitation:, decision: "accepted")
  end

  def self.reject(user:, invitation:)
    new(user:, hackathon: invitation.hackathon).respond(invitation:, decision: "rejected")
  end

  def self.cancel_invitation(user:, invitation:)
    new(user:, hackathon: invitation.hackathon).cancel_invitation(invitation:)
  end

  def self.update(user:, team:, attributes:)
    new(user:, hackathon: team.hackathon).update(team:, attributes:)
  end

  def self.remove_member(user:, team:, membership:)
    new(user:, hackathon: team.hackathon).remove_member(team:, membership:)
  end

  def self.leave(user:, team:)
    new(user:, hackathon: team.hackathon).leave(team:)
  end

  def self.transfer_leadership(user:, team:, membership:)
    new(user:, hackathon: team.hackathon).transfer_leadership(team:, membership:)
  end

  def self.dissolve(user:, team:)
    new(user:, hackathon: team.hackathon).dissolve(team:)
  end

  def initialize(user:, hackathon:)
    @user = user
    @hackathon = hackathon
  end

  def create(attributes:)
    eligibility = HackathonEligibilityService.call(
      user: @user,
      hackathon: @hackathon,
      participation_type: "team",
      team_setup: true
    )
    return failure(eligibility.code) unless eligibility.success?
    return failure(:already_in_team) if active_membership_for_hackathon

    name = attributes[:name].to_s.strip
    return failure(:invalid_name, [ "Enter a team name." ]) if name.blank? || name.length > 100

    logo = owned_logo(attributes[:logo_media_id])
    return failure(:invalid_logo) if attributes[:logo_media_id].present? && !logo

    limit = positive_limit(@hackathon.participation_settings["team_limit"])
    @reserved_capacity = @hackathon.reserve_capacity!(counter: "team_count", limit:)
    return failure(:team_capacity_reached) unless @reserved_capacity

    team = @hackathon.teams.create!(
      name:,
      description: attributes[:description].to_s.strip.first(2_000),
      leader: @user,
      leader_id: @user.id,
      member_count: 1,
      logo_media_id: logo&.id
    )
    TeamMember.create!(
      team:,
      hackathon_id: @hackathon.id,
      user: @user,
      role: "leader",
      status: "active"
    )
    ParticipantActivityService.record(user: @user, action: "team_created", related: team, team:)
    notify(
      @user,
      "team_created:#{team.id}",
      "team_created",
      "Team created",
      "You created #{team.name}.",
      team
    )
    @reserved_capacity = false
    Result.success(record: team, code: :created)
  rescue Mongoid::Errors::Validations => error
    TeamMember.where(team_id: team.id, user_id: @user.id).delete_all if team&.persisted?
    team&.destroy if team&.persisted?
    @hackathon.release_capacity!(counter: "team_count") if reserved_capacity?
    Result.failure(code: :invalid_team, errors: error.document.errors.full_messages)
  rescue Mongo::Error::OperationFailure => error
    raise unless error.code == 11_000

    TeamMember.where(team_id: team.id, user_id: @user.id).delete_all if team&.persisted?
    team&.destroy if team&.persisted?
    @hackathon.release_capacity!(counter: "team_count") if reserved_capacity?
    failure(:already_in_team)
  end

  def invite(team:, participant_id:, email:)
    return failure(:forbidden) unless team.leader_id == @user.id
    return failure(:invalid_team_status) unless team.status == "active"
    return failure(:invitation_limit) if team_member_count(team) >= maximum_team_size

    invitee = find_invitee(participant_id, email)
    return failure(:participant_not_found) unless invitee
    return failure(:cannot_invite_self) if invitee.id == @user.id
    return failure(:participant_inactive) unless active_participant?(invitee)
    return failure(:already_in_team) if TeamMember.where(hackathon_id: @hackathon.id, user_id: invitee.id, status: "active").exists?
    return failure(:already_invited) if TeamInvitation.where(team_id: team.id, invitee_id: invitee.id, status: "pending").where(:expires_at.gt => Time.current).exists?

    token = SecureRandom.urlsafe_base64(32)
    invitation = TeamInvitation.create!(
      team:,
      hackathon: @hackathon,
      inviter: @user,
      invitee:,
      token_digest: Authentication::Cryptography.digest(token),
      expires_at: 7.days.from_now,
      status: "pending"
    )
    ParticipantActivityService.record(
      user: @user,
      action: "team_member_invited",
      related: invitation,
      team:,
      details: { "invitee_id" => invitee.id.to_s }
    )
    notify(
      invitee,
      "team-invitation:#{invitation.id}",
      "team_invitation_received",
      "Team invitation",
      "#{@user.full_name} invited you to join #{team.name}.",
      invitation,
      action_url: "/dashboard/teams"
    )
    TeamInvitationDeliveryJob.perform_later(invitation.id.to_s, token) if AuthenticationMailer.delivery_configured?
    Result.success(record: invitation, code: :invited)
  rescue Mongoid::Errors::Validations => error
    Result.failure(code: :invalid_invitation, errors: error.document.errors.full_messages)
  rescue Mongo::Error::OperationFailure => error
    raise unless error.code == 11_000

    failure(:already_invited)
  end

  def respond(invitation:, decision:)
    return failure(:not_invited) unless invitation.invitee_id == @user.id
    return failure(:invalid_invitation) unless invitation.status == "pending"
    if invitation.expires_at.nil? || invitation.expires_at <= Time.current
      invitation.class.where(id: invitation.id, status: "pending")
        .update_all(status: "expired", updated_at: Time.current)
      return failure(:invitation_expired)
    end
    return failure(:invalid_decision) unless %w[accepted rejected].include?(decision)

    team = invitation.team
    if decision == "accepted"
      eligibility = HackathonEligibilityService.call(
        user: @user,
        hackathon: @hackathon,
        participation_type: "team",
        team:,
        require_minimum_team_size: false
      )
      return failure(eligibility.code) unless eligibility.success?
      return failure(:team_capacity_reached) unless team.reserve_member_slot!(limit: maximum_team_size)
    end

    TeamMember.create!(
      team:,
      hackathon_id: @hackathon.id,
      user: @user,
      role: "member",
      status: "active"
    ) if decision == "accepted"
    updated = TeamInvitation.where(id: invitation.id, invitee_id: @user.id, status: "pending")
      .where(:expires_at.gt => Time.current)
      .update_all(status: decision, responded_at: Time.current, updated_at: Time.current)
    unless updated == 1
      if decision == "accepted"
        TeamMember.where(team_id: team.id, user_id: @user.id, status: "active").delete_all
        team.release_member_slot!
      end
      return failure(:invitation_conflict)
    end

    invitation.reload
    action = decision == "accepted" ? "team_invitation_accepted" : "team_invitation_rejected"
    ParticipantActivityService.record(user: @user, action:, related: invitation, team:)
    notify(@user, "#{action}:#{invitation.id}:invitee", action, "Team invitation #{decision}", "Your invitation to #{team.name} was #{decision}.", invitation)
    notify(invitation.inviter, "#{action}:#{invitation.id}:inviter", action, "Team invitation #{decision}", "#{@user.full_name} #{decision} your invitation to #{team.name}.", invitation)
    Result.success(record: invitation, code: decision.to_sym)
  rescue Mongoid::Errors::Validations => error
    team&.release_member_slot! if decision == "accepted" && team
    Result.failure(code: :invalid_membership, errors: error.document.errors.full_messages)
  rescue Mongo::Error::OperationFailure => error
    raise unless error.code == 11_000

    team&.release_member_slot! if decision == "accepted" && team
    failure(:already_in_team)
  end

  def cancel_invitation(invitation:)
    return failure(:forbidden) unless invitation.team.leader_id == @user.id

    updated = TeamInvitation.where(id: invitation.id, team_id: invitation.team_id, status: "pending")
      .update_all(status: "revoked", updated_at: Time.current)
    return failure(:invitation_conflict) unless updated == 1

    invitation.reload
    ParticipantActivityService.record(user: @user, action: "team_invitation_revoked", related: invitation, team: invitation.team)
    Result.success(record: invitation, code: :revoked)
  end

  def update(team:, attributes:)
    return failure(:forbidden) unless team.leader_id == @user.id
    name = attributes[:name].to_s.strip
    return failure(:invalid_name, [ "Enter a team name." ]) if name.blank? || name.length > 100

    logo = owned_logo(attributes[:logo_media_id], team:)
    return failure(:invalid_logo) if attributes[:logo_media_id].present? && !logo

    team.assign_attributes(name:, description: attributes[:description].to_s.strip.first(2_000))
    team.logo_media_id = logo.id if logo
    return failure(:invalid_team, team.errors.full_messages) unless team.save

    ParticipantActivityService.record(user: @user, action: "team_updated", related: team, team:)
    Result.success(record: team, code: :updated)
  end

  def remove_member(team:, membership:)
    return failure(:forbidden) unless team.leader_id == @user.id
    return failure(:leader_transfer_required) if membership.user_id == team.leader_id
    return failure(:invalid_membership) unless membership.team_id == team.id && membership.status == "active"

    updated = TeamMember.where(id: membership.id, team_id: team.id, status: "active")
      .update_all(status: "removed", updated_at: Time.current)
    return failure(:membership_conflict) unless updated == 1

    team.release_member_slot!
    membership.reload
    ParticipantActivityService.record(user: @user, action: "team_member_removed", related: membership, team:)
    notify(membership.user, "team-member-removed:#{membership.id}", "team_member_removed", "Removed from team", "You were removed from #{team.name}.", team)
    Result.success(record: membership, code: :removed)
  end

  def leave(team:)
    membership = TeamMember.where(team_id: team.id, user_id: @user.id, status: "active").first
    return failure(:not_a_member) unless membership
    return failure(:leader_transfer_required) if team.leader_id == @user.id

    updated = TeamMember.where(id: membership.id, status: "active").update_all(status: "left", updated_at: Time.current)
    return failure(:membership_conflict) unless updated == 1

    team.release_member_slot!
    ParticipantActivityService.record(user: @user, action: "team_member_left", related: membership, team:)
    notify(team.leader, "team-member-left:#{membership.id}", "team_member_left", "Team member left", "#{@user.full_name} left #{team.name}.", team)
    Result.success(record: team, code: :left)
  end

  def transfer_leadership(team:, membership:)
    return failure(:forbidden) unless team.leader_id == @user.id
    return failure(:invalid_membership) unless membership.team_id == team.id && membership.status == "active"
    return failure(:invalid_membership) if membership.user_id == @user.id

    updated = Team.where(id: team.id, leader_id: @user.id, status: "active")
      .update_all(leader_id: membership.user_id, updated_at: Time.current)
    return failure(:leadership_conflict) unless updated == 1

    TeamMember.where(team_id: team.id, user_id: @user.id, status: "active").update_all(role: "member", updated_at: Time.current)
    TeamMember.where(id: membership.id, status: "active").update_all(role: "leader", updated_at: Time.current)
    team.reload
    ParticipantActivityService.record(user: @user, action: "team_leadership_transferred", related: team, team:)
    notify(membership.user, "team-leader:#{team.id}:#{team.updated_at.to_i}", "team_leadership_transferred", "You are the team leader", "You are now the leader of #{team.name}.", team)
    Result.success(record: team, code: :leadership_transferred)
  end

  def dissolve(team:)
    return failure(:forbidden) unless team.leader_id == @user.id
    return failure(:team_not_empty) unless team_member_count(team) == 1
    return failure(:team_has_activity) if Registration.where(team_id: team.id).exists? ||
      Submission.where(team_id: team.id).exists? || Project.where(team_id: team.id).exists?

    updated = Team.where(id: team.id, leader_id: @user.id, status: "active")
      .update_all(status: "archived", updated_at: Time.current)
    return failure(:team_conflict) unless updated == 1

    TeamMember.where(team_id: team.id, status: "active")
      .update_all(status: "left", updated_at: Time.current)
    TeamInvitation.where(team_id: team.id, status: "pending")
      .update_all(status: "revoked", updated_at: Time.current)
    @hackathon.release_capacity!(counter: "team_count")
    team.reload
    ParticipantActivityService.record(user: @user, action: "team_dissolved", related: team, team:)
    Result.success(record: team, code: :dissolved)
  end

  private

  def active_membership_for_hackathon
    TeamMember.where(hackathon_id: @hackathon.id, user_id: @user.id, status: "active").first
  end

  def active_participant?(user)
    user.role == "participant" && user.account_status == "active" && user.authenticated_status?
  end

  def find_invitee(participant_id, email)
    if participant_id.present? && BSON::ObjectId.legal?(participant_id.to_s)
      User.where(id: participant_id, role: "participant").first
    elsif email.present?
      normalized = email.to_s.strip.downcase
      User.where(normalized_email: normalized, role: "participant").first
    end
  end

  def team_member_count(team)
    TeamMember.where(team_id: team.id, status: "active").count
  end

  def maximum_team_size
    configured_size = @hackathon.participation_settings["maximum_team_size"].to_i
    configured_size.positive? ? configured_size.clamp(1, 100) : 4
  end

  def positive_limit(value)
    integer = value.to_i
    integer.positive? ? integer : nil
  end

  def owned_logo(media_id, team: nil)
    return if media_id.blank? || !BSON::ObjectId.legal?(media_id.to_s)

    asset = MediaAsset.where(
      id: media_id,
      purpose: "team_logo",
      resource_type: "image"
    ).first
    return unless asset
    return asset if asset.user_id == @user.id
    return asset if team&.logo_media_id == asset.id && MediaAccessService.allowed?(asset:, user: @user)

    nil
  end

  def reserved_capacity?
    @reserved_capacity == true
  end

  def notify(user, key, type, title, body, record, action_url: nil)
    NotificationService.notify(
      user:,
      type:,
      title:,
      body:,
      record:,
      action_url: action_url || "/dashboard/teams",
      deduplication_key: key
    )
  end

  def failure(code, errors = nil)
    Result.failure(code:, errors: errors || [ code.to_s.humanize ])
  end
end
