module Public
  class FaqsController < ApplicationController
    layout "information"

    CATEGORIES = [
      "General Questions",
      "Account and Registration",
      "Hackathons",
      "Participation",
      "Teams and Collaboration",
      "Project Submissions",
      "Organizations",
      "Judges and Reviews",
      "Careers and Opportunities",
      "Bounties",
      "Payments and Prizes",
      "Privacy and Security",
      "Technical Issues"
    ].freeze

    QUESTIONS = [
      [ "General Questions", "What is NEXORA?", "NEXORA is a platform for discovering hackathons, learning resources, career opportunities, and ways to collaborate around new ideas." ],
      [ "General Questions", "Who can use NEXORA?", "The application supports participant, organization, and judge account roles. Available workflows vary by role and some are still previews." ],
      [ "General Questions", "Is NEXORA free to use?", "The inspected application has no active payment checkout. Pricing or future paid services have not been established; the Growth page says membership checkout is unavailable." ],
      [ "General Questions", "How does the platform work?", "You can explore public opportunities and learning pages. Account-based registrations, team workflows, submissions, and reviews are being integrated and may not yet be available." ],
      [ "Account and Registration", "How do I create an account?", "Use Create account and select an account type. The registration flow asks for a name and email, then requests email verification when mail delivery is configured." ],
      [ "Account and Registration", "How do I verify my email?", "Enter the verification code sent by the configured mail service. If email delivery is unavailable, the application reports that it cannot send the code." ],
      [ "Account and Registration", "Can I sign in using Google?", "Google sign-in is available only when the deployment has valid Google OAuth credentials configured." ],
      [ "Account and Registration", "How can I reset my password?", "Use Forgot password. A reset email can be delivered only when an SMTP service is configured for the deployment." ],
      [ "Account and Registration", "How can I update my profile?", "Some account profile fields can be edited in the participant dashboard. Organization and judge profile editing is not connected yet." ],
      [ "Hackathons", "How do I find a hackathon?", "Browse the public Hackathons page to see listings available in the current deployment." ],
      [ "Hackathons", "How do I register for a hackathon?", "Participant registration and approval workflows are not implemented yet. Do not treat an event preview or dashboard link as a completed registration." ],
      [ "Hackathons", "Can I participate individually?", "Participation rules are event-specific. The current application does not yet provide a complete registration flow for individual or team participation." ],
      [ "Participation", "Can I withdraw from a hackathon?", "A participant withdrawal workflow is not currently available in the application." ],
      [ "Teams and Collaboration", "How do I create or join a team?", "The data model includes teams and memberships, but participant-facing team creation, invitations, and join workflows are not yet implemented." ],
      [ "Teams and Collaboration", "Can I invite a teammate?", "Team invitation and delivery features are not connected yet." ],
      [ "Project Submissions", "How do I submit a project?", "The submission schema supports a title, description, repository link, and demo link, but the participant submission workflow is not available yet." ],
      [ "Project Submissions", "Can I edit or resubmit my submission?", "Submission editing, file uploads, version history, and resubmission workflows have not been implemented." ],
      [ "Project Submissions", "What happens after submission?", "Judge-to-submission assignments, review progress, revision requests, and result publication are not fully connected. Check the event organizer's instructions." ],
      [ "Organizations", "Can an organization create a hackathon?", "The organization dashboard includes a client-side setup preview. It does not save or publish an event yet." ],
      [ "Organizations", "Can organizations manage registrations or invite judges?", "Those dashboard screens are previews; registration approval and invitation delivery require backend integration." ],
      [ "Judges and Reviews", "How do judges receive assignments?", "The application can associate judges with hackathons, but submission assignment queues are not modeled yet." ],
      [ "Judges and Reviews", "Can a judge submit a review or flag an issue?", "The evaluation and flag interfaces are previews. They do not save scores, submit feedback, or notify an administrator." ],
      [ "Careers and Opportunities", "How do I apply for an opportunity?", "Career listings may be previews. Application submission and application tracking are not connected yet." ],
      [ "Careers and Opportunities", "How does learning progress work?", "Learning resources are available, but persistent course progress is not implemented." ],
      [ "Bounties", "Can I claim or submit a bounty?", "The public bounty pages are available, but claim, submission, and reward workflows are not connected." ],
      [ "Payments and Prizes", "Does NEXORA process payments or prize payouts?", "No active checkout or payment-processing integration was found in the application. Organizers should publish and manage any event-specific prize terms independently until supported workflows exist." ],
      [ "Privacy and Security", "How is my account protected?", "The application uses password hashing, email verification flows, account status checks, rate limiting, role checks, and digested session tokens. This is not a security certification or guarantee." ],
      [ "Privacy and Security", "How can I manage active sessions?", "Signed-in users can review and revoke active sessions from Account security." ],
      [ "Privacy and Security", "How can I report a security issue?", "The Security page explains safe reporting. The report form is a preview and does not deliver reports; no verified security contact address is published." ],
      [ "Technical Issues", "Why did I not receive a verification or reset email?", "Email delivery depends on the deployment's SMTP configuration. The application displays an error when delivery is unavailable." ],
      [ "Technical Issues", "What should I do if a page is unavailable?", "Try again later and check the Status page. It currently has no live monitoring integration, so it cannot report real-time service health." ]
    ].freeze

    def index
      @page_title = "Frequently Asked Questions"
      @meta_description = "Answers about NEXORA accounts, hackathons, teams, submissions, judging, and opportunities."
      @canonical_url = "#{request.base_url}/faq"
      @faq_categories = CATEGORIES
      @faq_questions = QUESTIONS.map.with_index do |(category, question, answer), index|
        {
          id: "faq-#{index + 1}",
          category: category,
          question: question,
          answer: answer,
          search: [ category, question, answer ].join(" ").downcase
        }
      end
    end
  end
end
