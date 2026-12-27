module Public
  class PagesController < ApplicationController
    layout "information"

    PAGES = {
      "about" => {
        title: "About NEXORA",
        description: "NEXORA connects people and organizations through hackathons, learning, and opportunities.",
        group: "company",
        canonical: "/about"
      },
      "contact" => {
        title: "Contact NEXORA",
        description: "Contact NEXORA about support, partnerships, and platform questions.",
        group: "company",
        canonical: "/contact"
      },
      "community" => {
        title: "NEXORA Community",
        description: "Explore ways to participate, collaborate, learn, and share through NEXORA.",
        group: "company",
        canonical: "/community"
      },
      "partnerships" => {
        title: "Partner with NEXORA",
        description: "Explore partnership paths for organizations, universities, and communities.",
        group: "company",
        canonical: "/partnerships"
      },
      "press" => {
        title: "Press & Media",
        description: "Platform information and media resources for NEXORA.",
        group: "company",
        canonical: "/press"
      },
      "privacy" => {
        title: "Privacy Policy",
        description: "Draft overview of information handled by the NEXORA application.",
        group: "legal",
        canonical: "/privacy-policy"
      },
      "terms" => {
        title: "Terms and Conditions",
        description: "Draft terms for using the NEXORA platform, subject to legal review.",
        group: "legal",
        canonical: "/terms-and-conditions"
      },
      "cookies" => {
        title: "Cookie Policy",
        description: "Information about cookies configured in the NEXORA application.",
        group: "legal",
        canonical: "/cookie-policy"
      },
      "community_guidelines" => {
        title: "Community Guidelines",
        description: "Practical expectations for respectful, honest participation on NEXORA.",
        group: "legal",
        canonical: "/community-guidelines"
      },
      "intellectual_property" => {
        title: "Intellectual Property",
        description: "Draft information about user projects, platform content, and IP concerns.",
        group: "legal",
        canonical: "/intellectual-property"
      },
      "refunds" => {
        title: "Refund Policy",
        description: "NEXORA does not currently offer an active payment checkout in this application.",
        group: "legal",
        canonical: "/refund-policy"
      },
      "accessibility" => {
        title: "Accessibility",
        description: "NEXORA's accessibility intentions, current limitations, and feedback path.",
        group: "legal",
        canonical: "/accessibility"
      },
      "security" => {
        title: "Security Center",
        description: "A factual overview of security features visible in the NEXORA application.",
        group: "security",
        canonical: "/security"
      },
      "security_report" => {
        title: "Report a Security Issue",
        description: "Guidance for responsibly reporting a possible security issue to NEXORA.",
        group: "security",
        canonical: "/security/report"
      },
      "responsible_disclosure" => {
        title: "Responsible Disclosure",
        description: "Draft guidance for coordinated vulnerability reporting to NEXORA.",
        group: "security",
        canonical: "/responsible-disclosure"
      },
      "status" => {
        title: "Platform Status",
        description: "NEXORA does not currently publish live service monitoring or incident history.",
        group: "status",
        canonical: "/status"
      }
    }.freeze

    LEGAL_SECTIONS = {
      "privacy" => [
        [ "Introduction", "This draft describes application data fields and controls found in the repository. It is not an approved privacy notice; deployment practices and legal requirements must be confirmed before publication." ],
        [ "Scope of This Policy", "This draft concerns the NEXORA web application. It does not cover third-party services' own privacy practices." ],
        [ "Information We Collect", "The application schema supports account identity, profile, authentication, hackathon, team, project submission, evaluation, and security-event records. The fields available in code do not establish which optional fields are collected in every deployment." ],
        [ "Information You Provide", "Registration requests include a name, email address, account role, and password or configured identity-provider details. Profile fields include username, biography, phone number, timezone, language preference, and profile image." ],
        [ "Account Information", "Account records include name, email, role, verification and account status, profile details, and a password digest for password-based accounts. Passwords are not stored as plaintext by the authentication service." ],
        [ "Profile Information", "Profile visibility and which profile fields are public require product-owner confirmation. Do not assume that every account field is public." ],
        [ "Hackathon and Participation Information", "The application models organizations, hackathons, teams, team membership, judge associations, and announcements. Registration and participation data practices depend on workflows that are not yet implemented." ],
        [ "Project and Submission Information", "Submission records can contain a title, description, repository URL, demo URL, status, hackathon, and team association. File uploads and submission-version history are not implemented in the current application." ],
        [ "Organization and Judge Information", "Organization records include name, description, status, and an optional owner. Judge records associate a user with a hackathon and may include a specialization. Further organization and judge profile data is not defined in the current schema." ],
        [ "Technical and Device Information", "Authentication records can store IP address, user-agent, and device information. The application also records certain authentication audit events. Production web-server logging practices require operator confirmation." ],
        [ "How We Use Information", "The implemented authentication flows use account and verification data to support sign-in, email verification, password recovery, account status checks, session management, and rate limiting. Other product uses must be documented as those features are implemented." ],
        [ "How We Share Information", "Google sign-in can be enabled through deployment configuration, and outbound email can use an operator-configured SMTP provider. The identity of production providers, data-sharing terms, and any other recipients must be confirmed by the platform owner." ],
        [ "Public Profile Visibility", "The application owner must document which profile and project fields are visible to other users or the public. This draft makes no visibility guarantee." ],
        [ "Third-Party Services", "Google OAuth and SMTP are optional integrations configured by deployment operators. No analytics or advertising integration was found in the application source inspected for this draft; confirm production configuration before publication." ],
        [ "Cookies and Similar Technologies", "The application configures a Rails session cookie and an optional encrypted remember-me cookie. No analytics or advertising cookie is described here. See the Cookie Policy for the implementation details found in source." ],
        [ "Data Retention", "Temporary verification, reset, and session-related records have expiry mechanisms in application code. Retention periods for account, profile, project, audit, and operational data have not been established in this draft." ],
        [ "Data Security", "The application uses password hashing, digested authentication tokens, role checks, and secure cookie attributes in the relevant code paths. This does not establish encryption at rest, a certification, or a guarantee against unauthorized access." ],
        [ "International Data Transfers", "The production database host, storage region, and transfer arrangements were not verified. The owner must identify deployment locations and applicable safeguards." ],
        [ "Your Privacy Rights", "Available rights and request procedures depend on the users' locations and applicable law. A privacy contact and verified request-handling process must be designated." ],
        [ "Account Deletion", "A self-service account-deletion workflow was not found in the routes inspected. The owner must establish a deletion and data-request process before describing one as available." ],
        [ "Children's Privacy", "The platform's minimum age and child-user practices were not established. These points require owner and legal review." ],
        [ "Policy Updates", "The owner must define how material policy changes will be approved, dated, and communicated." ],
        [ "Contact Information", "No verified privacy contact address was supplied or found. Designate a monitored privacy contact before this draft is published as a final policy." ]
      ],
      "terms" => [
        [ "Introduction", "This is a working draft for NEXORA's web platform, not an approved contract. It must be reviewed by qualified counsel and the platform owner before use." ],
        [ "Acceptance of Terms", "The registration flow records a terms-accepted flag. The accepted terms version, presentation process, and enforceability require legal review." ],
        [ "Eligibility", "No platform-wide minimum age or geographic eligibility rule was verified. Event-specific organizers may need to publish their own requirements." ],
        [ "Account Registration", "Users provide account details and verify email where the configured delivery workflow is available. Google sign-in is optional and depends on deployment configuration." ],
        [ "Account Responsibilities", "Users should keep their credentials private, provide accurate information, and promptly report suspected unauthorized access. Additional account obligations require legal review." ],
        [ "User Conduct", "The Community Guidelines describe expected conduct. Enforcement authority, process, and appeal rights must be finalized by the owner and counsel." ],
        [ "Hackathon Participation", "Hackathon discovery is available. Registration and participation rules must be provided for each event; this application does not currently implement the registration workflow." ],
        [ "Team Participation", "The application models teams and team membership, but all team-creation, invitation, and event eligibility workflows are not implemented. Organizers should publish event-specific team rules." ],
        [ "Project Submissions", "Submission records support text and project links. Uploads, revision history, and participant-facing editing workflows are not currently available." ],
        [ "Intellectual Property", "This draft does not transfer ownership of user projects to NEXORA and does not grant a platform-wide reuse license. Event-specific licenses or permissions must be stated clearly and reviewed before an event opens." ],
        [ "User-Generated Content", "Users should submit only content they are authorized to share. Platform-wide content licenses, moderation rights, and removal procedures remain subject to legal review." ],
        [ "Organization Responsibilities", "Organization dashboard screens are available, but creation, registration management, invitations, and publication workflows are incomplete. Organizers must not rely on preview controls as completed operations." ],
        [ "Judge Responsibilities", "Judge workspace screens are available, but submission assignment, configured scoring, review submission, and flagging workflows are incomplete. Fairness and confidentiality procedures require event-specific rules." ],
        [ "Evaluation and Scoring", "Evaluation records can store feedback and scores. Criteria configuration, score calculation rules, review appeals, and result approvals must be defined for each competition." ],
        [ "Awards and Prizes", "No prize funding, payment, tax, delivery, or dispute process was established in the application. Organizers must provide complete award terms before inviting participants." ],
        [ "Career Opportunities", "Career listings may include preview content. NEXORA does not establish an employment relationship or guarantee a job or application outcome through those listings." ],
        [ "Bounties", "Bounty pages do not establish a payment processor or payment guarantee. Each bounty's eligibility, deliverables, review, and reward terms require an implemented and approved workflow." ],
        [ "Prohibited Activities", "Users should not misuse accounts, interfere with the platform, misrepresent submissions, or infringe others' rights. Specific enforcement provisions require legal review." ],
        [ "Platform Availability", "No uptime commitment or service-level agreement is offered by this draft. Live service monitoring is not integrated in the application." ],
        [ "Suspension and Termination", "Account status fields include suspended and deactivated states. Grounds, notice, review, and appeal procedures must be determined by the owner and counsel." ],
        [ "Limitation of Liability", "No limitation is stated here. Any such provision must be drafted and reviewed for the relevant jurisdictions." ],
        [ "Disclaimers", "No warranty disclaimer is stated here. Counsel must determine appropriate language and mandatory consumer protections." ],
        [ "Indemnification", "No indemnity obligation is established by this draft. Counsel review is required." ],
        [ "Third-Party Links", "The platform can link to external project and opportunity sites. Those sites operate under their own terms and privacy notices." ],
        [ "Changes to Terms", "The owner must determine how changes will be approved, versioned, and presented for acceptance." ],
        [ "Governing Law", "No governing law, court, or jurisdiction was supplied. This section must remain unresolved until counsel and the platform owner decide it." ],
        [ "Contact Information", "No verified legal contact address was supplied. Designate a contact before publishing final terms." ]
      ],
      "cookies" => [
        [ "What Are Cookies?", "Cookies are small values stored by a browser and returned to a site. This section describes cookie names and settings found in the application source." ],
        [ "Why We Use Cookies", "The configured cookies support the Rails session and the optional remember-me sign-in feature." ],
        [ "Essential Cookies", "The Rails session cookie is configured with the `_nexora_session` name. The application also uses an encrypted `nexora_remember` cookie when the user selects the remember-me option." ],
        [ "Preference Cookies", "No separate preference cookie was found in the application source inspected for this page." ],
        [ "Analytics Cookies", "No analytics-cookie integration was found in the application source inspected. Production deployment configuration should be checked before publication." ],
        [ "Third-Party Cookies", "Google OAuth can be enabled in deployment configuration. Any cookies set by Google or other external pages are governed by their respective providers; the app's complete production behavior has not been independently verified." ],
        [ "Cookie Preferences", "The application does not currently provide a cookie-preference panel. The essential session features may not work if these cookies are blocked." ],
        [ "Managing Cookies", "You can manage cookies through your browser. Removing the session cookie signs you out; removing the remember-me cookie prevents that browser from restoring a remembered session." ],
        [ "Policy Updates", "The owner must review this page whenever application or deployment cookie behavior changes." ],
        [ "Contact Information", "No verified privacy contact address was supplied. Designate one before publishing a final cookie policy." ]
      ],
      "community_guidelines" => [
        [ "Respect Everyone", "Treat participants, organizers, judges, mentors, and staff with courtesy. Disagreement should address ideas and evidence, not a person's identity." ],
        [ "Maintain Professional Conduct", "Communicate clearly, respect event channels, and follow organizer instructions that are published for the competition." ],
        [ "No Harassment or Discrimination", "Do not threaten, target, intimidate, or exclude people on the basis of personal characteristics." ],
        [ "No Plagiarism", "Credit sources, collaborators, datasets, libraries, and prior work. Do not present another person's work as your own." ],
        [ "No Misrepresentation", "Do not falsify identities, qualifications, project ownership, results, or eligibility information." ],
        [ "Respect Intellectual Property", "Share only materials you are authorized to use and follow licenses and event-specific rules." ],
        [ "Responsible Collaboration", "Agree on roles and attribution with teammates. Do not access accounts or private workspaces without permission." ],
        [ "Fair Competition", "Do not interfere with another team's work, manipulate judging, or exploit systems outside an event's published rules." ],
        [ "Honest Project Submissions", "Describe functionality and evidence accurately. Identify limitations, third-party components, and work completed before an event where requested." ],
        [ "Responsible Use of Platform Features", "Do not spam, probe other users' private data, upload malicious content, or disrupt service." ],
        [ "Reporting Violations", "Use the contact form to prepare a report; it is not connected to a delivery service yet. No response time or active moderation coverage is promised." ],
        [ "Moderation and Enforcement", "The platform's account schema supports status changes, but a published moderation process, consequence schedule, and appeal procedure have not been established. These require owner and legal review." ]
      ],
      "intellectual_property" => [
        [ "Ownership of User Content", "This draft does not claim ownership of user-created work. The owner and counsel must confirm any permissions needed to operate the service." ],
        [ "Project and Submission Ownership", "No platform-wide transfer of project ownership is stated. Project licenses, team contributions, and event-specific rights should be agreed by the relevant creators and described in each event's terms." ],
        [ "Organization-Provided Materials", "Organizations should identify material they provide and its usage terms before participants rely on it." ],
        [ "Third-Party Intellectual Property", "Users are responsible for respecting third-party rights and complying with applicable licenses when submitting work." ],
        [ "Copyright Complaints", "A formal notice process and designated agent have not been provided. Do not treat this draft as a legally compliant takedown procedure." ],
        [ "Trademark Usage", "Do not imply endorsement or affiliation by using another party's marks without permission. NEXORA brand permissions require owner approval." ],
        [ "Permission and Licensing", "Any platform license, event license, or participant-content permission must be explicitly documented and reviewed before use." ],
        [ "Reporting Infringement", "The contact form is a frontend preview and does not deliver reports. A verified recipient and response workflow must be designated." ],
        [ "Contact Information", "No verified intellectual-property contact address was supplied." ]
      ],
      "refunds" => [
        [ "Scope", "The inspected application does not expose a payment checkout or paid hackathon registration flow. NEXORA's growth page describes membership checkout as unavailable." ],
        [ "Eligibility", "No current in-app purchases or payment records were found to which a refund process could apply." ],
        [ "Cancellation", "No paid subscription or transaction-cancellation workflow is currently available in the application." ],
        [ "Refund Requests", "There is no refund-request endpoint or payment support contact configured. Do not submit payment details through the contact preview form." ],
        [ "Processing", "No payment processor or refund-processing timeline was established." ],
        [ "Non-refundable Items", "No non-refundable items are defined." ],
        [ "Event Cancellation", "Event cancellation and organizer refund obligations require event-specific terms and a future payment workflow." ],
        [ "Disputes", "A payment dispute process has not been established." ],
        [ "Contact", "If paid functionality is introduced, the owner must publish an approved refund policy and verified support channel before accepting payment." ]
      ],
      "accessibility" => [
        [ "Accessibility Commitment", "NEXORA intends to make its public information and product experiences usable by a broad range of people. This statement is not a certification or compliance claim." ],
        [ "Design Principles", "The application uses semantic HTML, labeled controls, focus styles, responsive layouts, and reduced-motion styling in parts of the interface. Coverage is not uniform or independently audited." ],
        [ "Keyboard Navigation", "Core navigation and forms are designed to be keyboard operable. Some complex flows may have limitations that have not yet been audited." ],
        [ "Screen Reader Support", "Headings, labels, status messages, and alternative text are used in selected interfaces. No complete screen-reader audit has been performed." ],
        [ "Color Contrast", "No formal contrast audit has been completed. Some colors or legacy sections may not meet the needs of every user." ],
        [ "Responsive Accessibility", "The site includes responsive layouts, but the complete public site has not been tested against every viewport, zoom level, or assistive technology." ],
        [ "Known Limitations", "Dashboard workflows and some forms remain previews or require backend integration. This page does not assert full accessibility conformance." ],
        [ "Reporting Accessibility Issues", "Use the Contact page to prepare a message. Contact delivery is not connected yet, so the form cannot currently send an accessibility report." ],
        [ "Improvement Process", "The owner should establish a supported feedback channel, triage process, and regular accessibility testing before making service-level commitments." ]
      ]
    }.freeze

    def show
      @page_key = params[:page]
      @page_data = PAGES[@page_key]
      return head :not_found unless @page_data

      @page_title = @page_data.fetch(:title)
      @meta_description = @page_data.fetch(:description)
      @canonical_url = "#{request.base_url}#{@page_data.fetch(:canonical)}"
      @noindex = @page_data[:group] == "legal"
      @legal_sections = LEGAL_SECTIONS[@page_key]
    end
  end
end
