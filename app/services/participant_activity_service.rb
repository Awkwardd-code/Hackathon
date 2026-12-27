class ParticipantActivityService
  def self.record(user:, action:, related: nil, hackathon: nil, team: nil, details: {})
    activity = ParticipantActivity.create!(
      user:,
      action:,
      related_type: related&.class&.name,
      related_id: related&.id,
      hackathon: hackathon || related_hackathon(related),
      team: team || related_team(related),
      details:
    )
    if activity.team
      TeamActivity.create!(
        team: activity.team,
        actor: user,
        action:,
        details: details.merge("related_type" => activity.related_type, "related_id" => activity.related_id&.to_s)
      )
    end
    activity
  end

  def self.related_hackathon(record)
    return record.hackathon if record.respond_to?(:hackathon)
    return record.team&.hackathon if record.respond_to?(:team)

    nil
  end
  private_class_method :related_hackathon

  def self.related_team(record)
    return record.team if record.respond_to?(:team)

    nil
  end
  private_class_method :related_team
end
