class DemoSeeder
  def self.call
    unless Rails.env.development? || Rails.env.test?
      raise "Demo data may only be seeded in development or test."
    end

    organization_owner = seed_user(
      email: "organizer@nexora.example.test",
      full_name: "NEXORA Demo Organizer",
      username: "demo_organizer",
      role: "organization"
    )
    organization = upsert(
      Organization,
      { owner_id: organization_owner.id, name: "NEXORA Demo Studio" },
      description: "A demo organization for exercising connected event workflows.",
      status: "approved"
    )

    event_start = (Time.zone.today + 30.days).in_time_zone.change(hour: 9)
    hackathon = upsert(
      Hackathon,
      { organization_id: organization.id, title: "NEXORA Build for Good Hackathon" },
      description: "A demo event connecting builders around practical community challenges.",
      short_description: "Build thoughtful tools for the communities around us.",
      mode: "online",
      status: "published",
      is_demo: true,
      starts_at: event_start,
      ends_at: event_start + 48.hours,
      registration_opens_at: Time.current - 1.day,
      registration_closes_at: event_start - 1.day,
      published_at: Time.current,
      featured: true,
      cover_image_url: "home/team-planning.jpg",
      tags: %w[Community Education Open-innovation],
      category: "Education",
      timezone: "UTC",
      participation_settings: {
        "mode" => "teams",
        "minimum_team_size" => 2,
        "maximum_team_size" => 5,
        "eligibility" => "Open to builders interested in community projects."
      },
      submission_settings: {
        "requirements" => "Submit a project demo and source repository.",
        "repository_required" => true,
        "demo_required" => true
      },
      judging_settings: {
        "criteria" => [
          { "name" => "Problem clarity", "weight" => 35 },
          { "name" => "Community impact", "weight" => 40 },
          { "name" => "Execution", "weight" => 25 }
        ]
      },
      awards: [
        { "place" => "First", "title" => "Community impact award", "amount" => 1000, "currency" => "USD" }
      ],
      sponsors: [ { "name" => "NEXORA Demo Partner" } ],
      faqs: [ { "question" => "Is this a real event?", "answer" => "No. This is demonstration data." } ]
    )

    participants = [
      seed_user(email: "maya@nexora.example.test", full_name: "Maya Chen", username: "maya_chen", role: "participant"),
      seed_user(email: "arjun@nexora.example.test", full_name: "Arjun Rao", username: "arjun_rao", role: "participant"),
      seed_user(email: "sam@nexora.example.test", full_name: "Sam Okafor", username: "sam_okafor", role: "participant"),
      seed_user(email: "noor@nexora.example.test", full_name: "Noor Ali", username: "noor_ali", role: "participant")
    ]
    teams = [
      upsert(Team, { hackathon_id: hackathon.id, name: "Civic Signals" }, description: "Making public information easier to find.", leader: participants.first, leader_id: participants.first.id, member_count: 2, is_demo: true),
      upsert(Team, { hackathon_id: hackathon.id, name: "Study Garden" }, description: "Helping learners build consistent study habits.", leader: participants.third, leader_id: participants.third.id, member_count: 2, is_demo: true)
    ]

    participants.each_with_index do |participant, index|
      team_index = index / 2
      team = teams.fetch(team_index)
      upsert(
        TeamMember,
        { team_id: team.id, user_id: participant.id },
        hackathon_id: hackathon.id,
        role: team.leader_id == participant.id ? "leader" : "member",
        status: "active"
      )
      upsert(
        Registration,
        { hackathon_id: hackathon.id, user_id: participant.id },
        team_id: team.id,
        participation_type: "team",
        answers: {},
        document_media_ids: [],
        terms_accepted_at: Time.current,
        eligibility_confirmed_at: Time.current,
        status: "confirmed",
        is_demo: true
      )
    end
    hackathon.update!(
      participant_registration_count: participants.length,
      team_count: teams.length
    )

    submissions = [
      [ teams.first, participants.first, "Civic Signals", "A searchable guide to local public services." ],
      [ teams.last, participants.third, "Study Garden", "A gentle planning tool for collaborative study groups." ]
    ].map do |team, owner, title, description|
      project = upsert(
        Project,
        { hackathon_id: hackathon.id, team_id: team.id },
        owner: owner,
        title: title,
        short_description: description,
        description: description,
        problem_statement: "Community members need a clearer way to find useful information.",
        proposed_solution: description,
        technical_implementation: "A demo project record for the NEXORA participant workflow.",
        technology_stack: %w[Rails MongoDB],
        repository_url: "https://github.com/example/#{title.parameterize}",
        demo_url: "https://example.test/#{title.parameterize}",
        status: "submitted",
        is_demo: true
      )
      upsert(
        Submission,
        { hackathon_id: hackathon.id, team_id: team.id, title: title },
        hackathon: hackathon,
        team: team,
        project: project,
        participant: owner,
        title: title,
        description: description,
        repository_url: project.repository_url,
        demo_url: project.demo_url,
        status: "submitted",
        version: 1,
        submitted_at: Time.current,
        snapshot: {
          "project_id" => project.id.to_s,
          "project_title" => title,
          "description" => description,
          "repository_url" => project.repository_url,
          "demo_url" => project.demo_url,
          "submitted_by_id" => owner.id.to_s
        },
        file_media_ids: [],
        is_demo: true
      )
    end

    participants.each do |participant|
      notification_key = "demo-registration:#{hackathon.id}:#{participant.id}"
      upsert(
        Notification,
        { deduplication_key: notification_key },
        user: participant,
        notification_type: "registration_confirmed",
        title: "Demo registration confirmed",
        body: "Your demo registration for #{hackathon.title} is confirmed.",
        related_type: "Hackathon",
        related_id: hackathon.id,
        action_url: "/dashboard/registrations",
        delivery_status: "not_configured",
        read: false
      )
      activity = upsert(
        ParticipantActivity,
        { user_id: participant.id, action: "demo_registration_created", related_type: "Hackathon", related_id: hackathon.id },
        hackathon: hackathon,
        team: teams.fetch(participants.index(participant) / 2),
        details: { "demo" => true }
      )
      upsert(
        TeamActivity,
        { team_id: activity.team_id, action: "demo_team_membership_created", actor_id: participant.id },
        details: { "demo" => true }
      )
    end

    judges = [
      [ "judge1@nexora.example.test", "Rina Patel", "product design" ],
      [ "judge2@nexora.example.test", "Leo Martinez", "civic technology" ]
    ].map do |email, name, specialization|
      judge_user = seed_user(
        email: email,
        full_name: name,
        username: email.split("@").first,
        role: "judge"
      )
      judge = upsert(
        Judge,
        { hackathon_id: hackathon.id, user_id: judge_user.id },
        specialization: specialization
      )
      judge
    end

    judges.zip(submissions).each do |judge, submission|
      next unless submission

      evaluation = upsert(
        Evaluation,
        { judge_id: judge.id, submission_id: submission.id },
        feedback: "Demo review: clear problem framing and a thoughtful first prototype."
      )
      score = evaluation.scores.find_or_initialize_by(criterion: "Problem clarity")
      score.value = 4.5
      score.save!
    end

    upsert(
      Announcement,
      { hackathon_id: hackathon.id, title: "Welcome to Build for Good" },
      body: "Explore the challenge, meet your team, and build with care.",
      published_at: Time.current,
      is_demo: true
    )

    puts "Demo data ready: 1 approved organization, 1 unpublished-from-public-list demo hackathon, 4 registrations, 2 teams, 2 projects, 2 submissions, 2 judges, and 2 evaluations."
  end

  def self.seed_user(email:, full_name:, username:, role:)
    existing_user = User.where(normalized_email: email.downcase).first
    if existing_user && existing_user.provider != "demo_seed"
      raise "Refusing to overwrite a non-demo account that uses a demo email address."
    end

    upsert(
      User,
      { normalized_email: email.downcase },
      name: full_name,
      full_name: full_name,
      email: email,
      username: username,
      role: role,
      provider: "demo_seed",
      provider_uid: email.downcase,
      email_verified: true,
      email_verified_at: Time.current,
      account_status: "active"
    )
  end
  private_class_method :seed_user

  def self.upsert(model, identity, attributes)
    record = model.find_or_initialize_by(identity)
    record.assign_attributes(attributes)
    record.save!
    record
  end
  private_class_method :upsert
end
