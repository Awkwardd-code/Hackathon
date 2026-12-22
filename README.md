# NEXORA - Hackathon Management Platform

NEXORA is a Rails foundation for a MongoDB-backed hackathon management platform. This repository establishes the application architecture, routes, document models, and test configuration. It intentionally does not implement finished UI or product business logic.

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
3. Create a database for development and test environments.
4. Set `MONGODB_URI` to the SRV connection string.
5. Set optional Google OAuth credentials in `GOOGLE_CLIENT_ID` and `GOOGLE_CLIENT_SECRET`.

The development and test configurations accept local MongoDB fallbacks, so Rails can boot without an immediate live database connection.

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
- **Homepage:** the root page is an original NEXORA landing page with responsive audience tabs, a video-highlight grid, a double-row automatically scrolling community-story carousel with varied paper-card sizes and an accessible image dialog, editorial cards, a photo gallery, on-stage topic spotlights, and a photo-backed closing call to action.
- **Newsroom:** `/announcements` provides a responsive article grid with client-side search and category filtering.
- **Skills:** `/skills` provides a searchable, category-filtered catalog of guided skill paths with responsive cards.
- **Careers:** `/careers` includes a responsive role listing, role details, an applications empty state, and a local-only job-posting preview form.
- **Photography:** homepage photos are hosted locally from Unsplash URLs under the Unsplash License; visitors do not load these images from a third-party host.

## Tests and quality checks

```powershell
bundle exec rspec
bundle exec rubocop
bundle exec rails routes
bundle exec rails runner "puts Mongoid::VERSION"
```

MongoDB-dependent specs require a reachable test database.

## Project structure

- `app/controllers`: public, authentication, participant, organization, judge, and admin placeholders
- `app/models`: Mongoid documents and embedded structures
- `app/services`: future application service boundaries
- `app/policies`: role-based authorization placeholders
- `app/javascript`: Importmap and Stimulus setup
- `app/views`: minimal ERB placeholders
- `config/routes.rb`: organized RESTful route namespaces
- `config/mongoid.yml`: environment-based Mongoid configuration
- `spec`: RSpec helpers, model specs, request specs, and factories

## Development roadmap

1. Implement authentication and email verification.
2. Complete organization and hackathon CRUD operations.
3. Implement team registration and invitations.
4. Add submission and file storage workflows.
5. Implement judge assignment and evaluation scoring.
6. Build participant, organization, judge, and administrator dashboards.
7. Add notifications, announcements, reports, and system configuration.
