module Public
  class GuidesController < ApplicationController
    layout "information"

    AUDIENCES = {
      "participants" => [
        [ "Create an account", "Register as a participant and verify your email when delivery is configured.", "/register" ],
        [ "Explore opportunities", "Browse hackathons, learning resources, career previews, and bounties.", "/hackathons" ],
        [ "Complete your profile", "Update supported participant profile fields from your dashboard.", "/dashboard/profile" ],
        [ "Check workflow availability", "Registrations, team invitations, project uploads, and learning progress are not fully connected.", "/dashboard" ]
      ],
      "organizations" => [
        [ "Sign in as an organization", "Use an organization-role account to access the separate organizer workspace.", "/organization/dashboard" ],
        [ "Review existing events", "Only hackathons linked to your organization account appear in the workspace.", "/organization/hackathons" ],
        [ "Preview event setup", "The guided wizard validates steps and previews a cover image locally, but does not save or publish an event.", "/organization/hackathons/new" ],
        [ "Plan backend workflows", "Registration management, invitations, judging assignments, announcements, and results publication need integration.", "/organization/help" ]
      ],
      "judges" => [
        [ "Sign in as a judge", "Use a judge-role account to reach the review-focused workspace.", "/judge/dashboard" ],
        [ "Review linked hackathons", "Hackathons appear when an association exists for the signed-in judge.", "/judge/hackathons" ],
        [ "Check assignment availability", "Submission assignment queues are not yet modeled. Do not treat unassigned submissions as your review work.", "/judge/submissions" ],
        [ "Use preview tools carefully", "Example scoring and flag forms do not save or submit evaluations.", "/judge/help" ]
      ]
    }.freeze

    def index
      @page_title = "Getting Started"
      @meta_description = "Role-specific guides for participants, organizations, and judges using NEXORA."
      @canonical_url = "#{request.base_url}/getting-started"
      @audiences = AUDIENCES
    end
  end
end
