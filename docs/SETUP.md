# NEXORA setup

## Requirements

- Ruby 3.4 and Bundler
- MongoDB (local or Atlas)
- A Google OAuth web client, SMTP server, and Cloudinary account only when enabling those optional integrations

## Local development

1. Run `bundle install`.
2. Copy `.env.example` to `.env` and configure `MONGODB_URI`. Keep `MONGODB_TEST_URI` pointed at a separate test database.
3. Run `bundle exec rails db:mongoid:create_indexes`.
4. Start the app with `bundle exec rails server -b 127.0.0.1 -p 3000`.
5. Open `http://localhost:3000`.

Optional Google OAuth, email delivery, and Cloudinary setup is described in [Google OAuth](./GOOGLE_OAUTH.md), [email configuration](./EMAIL_CONFIGURATION.md), and [Cloudinary](./CLOUDINARY.md).

The app can start locally with optional integrations unset. Production startup requires a valid MongoDB URI and HTTPS `APP_BASE_URL`; incomplete optional provider configuration is rejected.

## Health endpoints

- `GET /health/live` checks Rails process liveness and does not ping dependencies.
- `GET /health/ready` checks MongoDB readiness and reports SMTP/Cloudinary as configured or unconfigured (not externally verified).
- `GET /health` is an alias for readiness.

Readiness returns HTTP 503 when MongoDB is unavailable. Health responses do not include credentials or stack traces.

## Demo data

Run `bundle exec rails db:seed` only in development or test. The seeder rejects production and refuses to overwrite a non-demo user that already uses a demo account email.
