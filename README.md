# NEXORA - Hackathon Management Platform

NEXORA is a Rails application for a MongoDB-backed hackathon management platform. It includes responsive public-facing pages, an email-based account authentication foundation, and connected records for registrations, teams, submissions, and judging.

## Technology stack

- Ruby 3.4.12
- Ruby on Rails 8.1.4
- MongoDB Atlas or local MongoDB
- Mongoid 9
- Hotwire: Turbo and Stimulus
- Tailwind CSS 4
- Importmap
- ERB
- dotenv-rails
- RSpec, FactoryBot, Faker
- RuboCop

## Requirements

- Ruby 3.4 with a native build toolchain
- Bundler
- MongoDB Atlas or a local MongoDB server
- Node.js is not required for the default Importmap/Tailwind setup

## Installation

```powershell
cd E:\Projects\NEXORA
bundle install
copy .env.example .env
```

Set the MongoDB values in `.env`. Never commit real credentials.

## MongoDB Atlas setup

1. Create a MongoDB Atlas cluster and database user.
2. Add the application IP address to Atlas Network Access.
3. Create a development database and configure `MONGODB_URI`.
4. Use a separate local or disposable database in `MONGODB_TEST_URI`; tests never fall back to the development/Atlas URI.
5. Set optional Google OAuth credentials and callback URI in `GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET`, and `GOOGLE_REDIRECT_URI`.

The development and test configurations accept local MongoDB fallbacks, so Rails can boot without an immediate live database connection.

## Authentication configuration

- Configure `SMTP_ADDRESS`, `SMTP_PORT`, `MAILER_FROM_ADDRESS`, and the optional SMTP credentials, plus an absolute `APP_BASE_URL`, to send verification and password-reset emails. Without SMTP, registration and password recovery report that email delivery is unavailable instead of pretending to send messages.
- Google sign-in is enabled only when the client ID, secret, and valid callback URI are configured. Register the exact `GOOGLE_REDIRECT_URI` as an Authorized redirect URI for that OAuth client in Google Cloud Console. For local development with `APP_BASE_URL=http://localhost:3000`, use `http://localhost:3000/auth/google_oauth2/callback`; production must use the matching HTTPS application host.
- Production boot validates the MongoDB URI and HTTPS application base URL, and rejects partial Google, SMTP, or malformed Cloudinary configuration. Test boot rejects a test MongoDB URI that points to the development database.
- `GET /health/live` checks process liveness. `GET /health/ready` and `GET /health` report MongoDB readiness plus optional SMTP/Cloudinary configuration state without disclosing secrets.
- See [setup](docs/SETUP.md), [environment variables](docs/ENVIRONMENT_VARIABLES.md), [authentication](docs/AUTHENTICATION.md), [Google OAuth](docs/GOOGLE_OAUTH.md), [email](docs/EMAIL_CONFIGURATION.md), [Cloudinary](docs/CLOUDINARY.md), [security](docs/SECURITY.md), and [testing](docs/TESTING.md) for operational details and external verification status.
- Sessions and remember-me tokens are stored as digests in MongoDB. Configure production HTTPS and run `bundle exec rails db:mongoid:create_indexes` before enabling account traffic.
- To provision the first administrator, set `ADMIN_BOOTSTRAP_ENABLED=true` temporarily and run `bundle exec rake auth:bootstrap_admin ADMIN_EMAIL=verified-user@example.com`. Disable the flag immediately afterward. The selected account must already be active and email-verified.
- Configure `CLOUDINARY_URL` in `.env` to enable image uploads. The authenticated `POST /media` endpoint uses one shared service, verifies image content and size, and stores owner- and purpose-scoped media records. Uploads return an explicit unavailable response until Cloudinary is configured.

## Demo data

Run `bundle exec rails db:seed` in development or test to create repeatable NEXORA demo records: an approved organization, a published hackathon, participants and registrations, teams, submissions, judges, evaluations, and a published announcement. The seeder is disabled in production and uses stable record identities so reruns update rather than duplicate demo data.

## Organization and event publishing

Organization event drafts are private and may be incomplete. The seven-step workspace autosaves them; the preview renders the shared public event card. Submitting requires the event details, registration and submission schedule, judging schedule and weighted criteria, results time, and format-specific location or event URL. A hackathon follows `draft → pending_approval → approved → published`; admins may instead request changes or reject it. An organization must be approved before its event can be published. Public queries exclude unpublished, unapproved, and demo records.

Organization owners can manage profile/settings, member roles, invitations, and announcements. Invitations are email-bound, expire after seven days, and are accepted once by an authenticated organization account. Email notifications are queued; configure and run the deployment's Active Job worker and SMTP before relying on delivery.

Mongoid model indexes include unique event slugs, organization-scoped draft tokens, invitation token digests, and moderation/query indexes. Create the declared indexes for the configured database with `bundle exec rails db:mongoid:create_indexes` before enabling these workflows. Review existing data and take an appropriate backup before applying index changes in a populated production database.

## Run the application

```powershell
bin\rails server
```

Or run the Rails and Tailwind processes:

```powershell
bin\dev
```

Open `http://localhost:3000`.

## Brand system

- **Logo:** `app/assets/images/nexora-logo.svg` is the scalable NEXORA wordmark and is also used as the site favicon.
- **Theme:** deep navy surfaces with warm orange calls to action, lime accents, and soft off-white text.
- **Palette:** background `#0E1822`, surface `#14232F`, raised surface `#1B2C39`, orange `#F4774B`, lime `#B8EE76`, text `#F4F6F8`.
- **Typography:** Inter with Segoe UI and system sans-serif fallbacks; no remote font dependency.
- **Shared shell:** the application layout renders responsive header/footer partials from `app/views/shared`.
- **Participant workspace:** `/dashboard` provides an isolated responsive app shell and pages for hackathons, registrations, teams, projects, submissions, learning, achievements, careers, bounties, notifications, profile, settings, security, and activity. Participant-owned records are scoped to the signed-in user or their team memberships. The existing Portfolio lessons remain linked from the learning hub.
- **Participant feature gaps:** achievement/points, bounty, course-progress, team invite/create, project create/edit, application, and submission-upload workflows do not yet have persistence/endpoints. Registrations and profile images are connected to backend records; public sample career listings are labeled as previews.
- **Organization workspace:** `/organization/dashboard` and the `/organization/*` workspace routes provide a separate responsive management shell for overview, hackathons, the creation wizard, event management, registrations, participants, teams, invitations, submissions, judges, judging, results, announcements, analytics, organization profile/team/verification/settings, notifications, security, and help.
- **Judge workspace:** `/judge/dashboard` and the `/judge/*` workspace routes provide a separate responsive evaluation shell for overview, assigned hackathons/submissions, submission details, evaluation preview, flag preview, completed reviews, revisions, statistics, history, profile, availability, notifications, settings, and help.
- **Workspace interactions:** organization hackathon setup is a persistent seven-step wizard with debounced draft autosave, recovery, server-side validation, Cloudinary media ownership checks, and a preview that reuses the public event presentation. Admins can review event submissions and approve organizations; approved organizations can publish approved events. Organization profiles/settings, member roles, expiring invitations, announcements, and notifications use persisted, organization-scoped records. Record lists support local search, status filtering, and pagination; judge score examples calculate a local preview total; settings and flag forms explicitly remain previews.
- **Organization/judge backend gaps:** registration approval, participant/team workflows, submission uploads and private-submission access, judge assignment, persisted evaluations/results, profile verification documents, analytics events, and end-to-end notification delivery still need operational workflows or external infrastructure. Empty and preview states do not invent production records or claim changes were saved.
- **Public visibility:** public hackathon and announcement pages resolve persisted records by slug and exclude drafts, unapproved organizations, and demo records. An event becomes visible only after organization approval, event moderation, and publication.
- **Administrator workspace:** `/admin/dashboard` and `/admin/*` provide a responsive, administrator-only shell with current user/event metrics, user and organization/hackathon/judge directories, read-only views of teams, submissions, evaluations, announcements, authentication events and active admin sessions, plus account role/status actions that require an audit reason. Organization and hackathon moderation decisions are persisted with review history. The dashboard reports only data supported by existing records; CMS editing, support-ticket workflows, payment analytics, error monitoring, backups, and configurable admin permissions remain unavailable rather than simulated.
- **Homepage:** the root page is an original NEXORA landing page with responsive audience tabs, a video-highlight grid, a double-row automatically scrolling community-story carousel with varied paper-card sizes and an accessible image dialog, editorial cards, a photo gallery, on-stage topic spotlights, and a photo-backed closing call to action.
- **Newsroom:** `/announcements` provides a responsive article grid with client-side search and category filtering.
- **Skills:** `/skills` provides a searchable, category-filtered catalog of guided skill paths with responsive cards.
- **Careers:** `/careers` includes a responsive role listing, role details, an applications empty state, and a local-only job-posting preview form.
- **Company and support information:** `/about`, `/contact`, `/community`, `/partnerships`, `/press`, `/faq`, `/help-center`, `/help-center/articles/:slug`, and `/getting-started` provide responsive, role-aware information and guides. Contact and partnership forms are frontend-only previews; they do not send or store messages.
- **Policies, security, and status:** `/privacy-policy`, `/terms-and-conditions`, `/cookie-policy`, `/community-guidelines`, `/intellectual-property`, `/refund-policy`, `/accessibility`, `/security`, `/security/report`, `/responsible-disclosure`, and `/status` explain current application capabilities and gaps. Legal/policy documents are drafts requiring owner and legal review; they are marked `noindex`. No verified contact channels, disclosure commitment, live status monitoring, uptime, or certification are claimed.
- **Sitemaps:** `/sitemap` provides a grouped HTML index and `/sitemap.xml` lists implemented public pages and help articles.
- **Photography:** homepage photos are hosted locally from Unsplash URLs under the Unsplash License; visitors do not load these images from a third-party host.

## Tests and quality checks

```powershell
bundle exec rspec
bundle exec rubocop
bundle exec rails routes
bundle exec rails runner "puts Mongoid::VERSION"
```

MongoDB-dependent specs require a reachable test database configured through `MONGODB_TEST_URI`; never point tests at production data.

## Project structure

- `app/controllers`: public, authentication, participant, organization, judge, and admin placeholders
- `app/models`: Mongoid documents and embedded structures
- `app/services`: reusable application services, including Cloudinary media upload
- `app/policies`: role-based authorization placeholders
- `app/javascript`: Importmap and Stimulus setup
- `app/views`: shared public information, role workspaces, and application templates
- `config/routes.rb`: organized RESTful route namespaces
- `config/mongoid.yml`: environment-based Mongoid configuration
- `spec`: RSpec helpers, model specs, request specs, and factories

## Development roadmap

1. Complete registration approval and participant/team workflows.
2. Add submission file storage workflows.
3. Implement judge assignment, configured evaluation criteria, and persisted scoring workflows.
4. Complete participant and organization/judge backend integrations; the separate workspace frontend shells are now in place.
5. Add CMS, support-ticket, and end-to-end notification-delivery workflows for participant and administrator operations.
6. Add platform-wide audit coverage, configurable administrator permissions, error monitoring, backup history, and system configuration.
