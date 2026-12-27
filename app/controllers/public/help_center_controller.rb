module Public
  class HelpCenterController < ApplicationController
    layout "information"

    ARTICLES = {
      "getting-started" => {
        category: "Getting Started",
        title: "Getting started with NEXORA",
        intro: "A practical tour of the public pages and account features currently available.",
        sections: [
          [ "Choose an account type", "Registration supports participant, organization, and judge roles. The available workflows differ, and several dashboard actions are previews." ],
          [ "Verify your email", "The account flow requests an email verification code. Delivery depends on the deployment's configured mail service." ],
          [ "Explore the platform", "Browse public hackathon listings, skill resources, career previews, and bounties. Check each page for current availability." ],
          [ "Know what is not connected", "Hackathon registration, participant team invitations, submission workflows, and many organizer and judge actions require backend integration." ]
        ]
      },
      "account-management" => {
        category: "Account Management",
        title: "Manage your NEXORA account",
        intro: "Account controls depend on your role and the services configured for this deployment.",
        sections: [
          [ "Create and verify an account", "Create an account with a supported role and verify the email address through the code sent by the configured mail provider." ],
          [ "Sign in and recover access", "Password sign-in and password recovery are available in the interface. Google sign-in and outbound email depend on deployment configuration." ],
          [ "Review active sessions", "Signed-in users can open Account security to inspect active sessions and revoke sessions." ],
          [ "Update profile information", "Some participant account fields can be edited. Expanded organization and judge profile settings are not connected." ]
        ]
      },
      "finding-hackathons" => {
        category: "Finding Hackathons",
        title: "Find hackathons",
        intro: "Use public listings to explore event information currently available on NEXORA.",
        sections: [
          [ "Browse public events", "Open Hackathons from the main navigation and use the listing controls available on that page." ],
          [ "Review event details", "Read the event's format, status, dates, and published description. Do not assume that an event listing means registration is open." ],
          [ "Registration status", "Participant registration and eligibility checks are not yet implemented in this application." ]
        ]
      },
      "joining-a-hackathon" => {
        category: "Joining a Hackathon",
        title: "Joining a hackathon",
        intro: "Registration and participation workflows are still being built.",
        sections: [
          [ "Read the organizer's instructions", "Eligibility, team size, deadlines, and event requirements are specific to each organizer." ],
          [ "Registration is not available", "The current application does not persist participant registrations or approvals. A preview or link is not a confirmed registration." ],
          [ "Need event-specific help?", "Use the Contact page to prepare an inquiry. Contact form delivery is not connected yet." ]
        ]
      },
      "creating-teams" => {
        category: "Teams and Collaboration",
        title: "Teams and collaboration",
        intro: "NEXORA models teams and team memberships, but participant-facing team workflows are incomplete.",
        sections: [
          [ "Team creation and joining", "The participant dashboard does not yet persist team creation, invitations, or join requests." ],
          [ "Coordinate outside the platform", "Until collaboration tools are available, use a communication method agreed upon by your teammates and event organizer." ],
          [ "Attribution", "Agree with collaborators on project ownership, contributions, and credits before submitting work." ]
        ]
      },
      "submitting-projects" => {
        category: "Project Submissions",
        title: "Project submissions",
        intro: "Submission records support basic project details, but the end-to-end participant submission flow is not connected.",
        sections: [
          [ "Current submission fields", "The data model supports a title, description, repository URL, demo URL, status, team, and hackathon association." ],
          [ "Not yet available", "Participant submission creation, file uploads, editing, version history, and resubmission are not implemented." ],
          [ "Project rights", "Follow the event's published terms and use only work and materials you are authorized to submit." ]
        ]
      },
      "reviewing-submissions" => {
        category: "Reviewing Submissions",
        title: "Reviewing submissions",
        intro: "Judge and organizer review screens currently distinguish previews from persisted evaluations.",
        sections: [
          [ "Judge assignments", "A judge can be associated with a hackathon, but submission assignment queues are not modeled yet." ],
          [ "Evaluation records", "The application has evaluation and score data structures, but configured criteria and review submission are not connected." ],
          [ "Flagging and revisions", "Flag reports, revision workflows, and administrative review are not available in the current application." ]
        ]
      },
      "organization-management" => {
        category: "Organization Management",
        title: "Organization management",
        intro: "The organization workspace displays scoped records and interface previews.",
        sections: [
          [ "Open your workspace", "Sign in with an organization account to open the organization dashboard." ],
          [ "Hackathon setup", "The seven-step creation wizard is a client-side preview and does not save or publish an event." ],
          [ "Participants, judges, and results", "Registration approvals, invitation delivery, judging assignments, and result publication need backend integration." ]
        ]
      },
      "judge-guidelines" => {
        category: "Judge Guidelines",
        title: "Judge workspace guidance",
        intro: "The judge workspace is a design preview and must not be treated as an operational assignment queue.",
        sections: [
          [ "Assignments", "The current data model associates judges with hackathons, not with specific pending submissions." ],
          [ "Criteria and scoring", "Example score fields are marked as examples. Evaluation criteria must come from the relevant event configuration." ],
          [ "Fair and constructive feedback", "Use evidence, apply event-specific criteria consistently, and avoid treating a flag as a rejection." ]
        ]
      },
      "careers-and-bounties" => {
        category: "Careers and Bounties",
        title: "Careers, learning, and bounties",
        intro: "Explore public resources while noting which user workflows are currently available.",
        sections: [
          [ "Career opportunities", "Career listings may be preview content. Job applications and application tracking are not persisted." ],
          [ "Learning resources", "Skill pages contain learning material, but saved course progress is not implemented." ],
          [ "Bounties", "Bounty claim, submission, and reward workflows are not connected. Do not infer payment terms from a listing." ]
        ]
      },
      "troubleshooting" => {
        category: "Troubleshooting",
        title: "Troubleshooting",
        intro: "Common issues related to account access and services that depend on deployment configuration.",
        sections: [
          [ "Verification or password email did not arrive", "Email delivery depends on configured SMTP. The application reports when delivery is unavailable; try again later or use another account recovery route if provided." ],
          [ "Google sign-in is unavailable", "Google OAuth is enabled only when the deployment has valid client credentials and callback configuration." ],
          [ "A dashboard action did not save", "Many organization and judge controls are explicitly preview-only. Confirm the page says an action is connected before relying on it." ],
          [ "Check service status", "The Status page has no live monitoring feed, so it cannot confirm current service health." ]
        ]
      }
    }.freeze

    def index
      @page_title = "Help Center"
      @meta_description = "Guides to NEXORA accounts, hackathons, teams, submissions, and platform workflows."
      @canonical_url = "#{request.base_url}/help-center"
      @articles = article_cards
    end

    def show
      @article = ARTICLES[params[:slug]]
      return head :not_found unless @article

      @page_title = @article.fetch(:title)
      @meta_description = @article.fetch(:intro)
      @canonical_url = "#{request.base_url}/help-center/articles/#{params[:slug]}"
      @reading_minutes = [ (@article.fetch(:sections).sum { |section| section.last.split.size } / 200.0).ceil, 1 ].max
      @related_articles = article_cards.reject { |article| article[:slug] == params[:slug] }.first(3)
    end

    private

    def article_cards
      ARTICLES.map do |slug, article|
        { slug: slug, category: article.fetch(:category), title: article.fetch(:title), intro: article.fetch(:intro) }
      end
    end
  end
end
