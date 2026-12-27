# NEXORA Vercel deployment

NEXORA is a Rails monolith. It should be deployed to Vercel with the Container Runtime using [Dockerfile.vercel](Dockerfile.vercel), not as an ordinary Ruby Function or `api/index.rb` application.

Vercel Container Runtime is a beta feature and must be enabled for the project/account. Select the Container runtime and Dockerfile in the Vercel project settings rather than configuring `@vercel/docker` in `vercel.json` (that builder is not currently installable through this Vercel CLI).

The repository includes both `Dockerfile` and `Dockerfile.vercel`. Configure the project to use `Dockerfile` when the dashboard/runtime supports automatic Dockerfile detection; `Dockerfile.vercel` can be selected explicitly if the project provides a Dockerfile override.

## Required environment

Set these variables in the Vercel project:

- `MONGODB_URI`: MongoDB Atlas or another persistent MongoDB connection URI.
- `SECRET_KEY_BASE`: a cryptographically random production key.
- `APP_BASE_URL`: canonical HTTPS deployment URL, for example `https://nexora.example.com`.
- `GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET`, `GOOGLE_REDIRECT_URI`.
- `CLOUDINARY_CLOUD_NAME`, `CLOUDINARY_API_KEY`, `CLOUDINARY_API_SECRET` (or a complete `CLOUDINARY_URL` supported by the application).
- `MAILER_FROM_ADDRESS`, `SMTP_ADDRESS`, `SMTP_PORT`, `SMTP_USERNAME`, `SMTP_PASSWORD`, `SMTP_DOMAIN`, `SMTP_AUTHENTICATION`.

Optional MongoDB settings default to 10/1 pool sizes and 30-second timeouts:

- `MONGODB_MAX_POOL_SIZE`
- `MONGODB_MIN_POOL_SIZE`
- `MONGODB_SERVER_SELECTION_TIMEOUT_MS`
- `MONGODB_CONNECT_TIMEOUT_MS`

Do not commit `.env`, `config/master.key`, credentials keys, database credentials, or provider secrets.

## MongoDB Atlas

Use the region closest to the Vercel container region. Configure Atlas Network Access for the deployed egress addresses or an appropriate VNet/private-network integration. Do not use a local MongoDB or container filesystem for production persistence.

The application uses MongoDB directly and does not rely on Active Record migrations. Run indexes/bootstrap tasks deliberately in a release process, not on every container start.

## OAuth and domains

Set `GOOGLE_REDIRECT_URI` to the deployed HTTPS callback, normally `https://<domain>/auth/google_oauth2/callback`, and add the same URI in Google OAuth credentials. Configure the canonical custom domain in Vercel and `APP_BASE_URL`.

Rails permits the configured canonical host and `*.vercel.app` hosts. Preview deployments should be restricted appropriately if previews must not expose authenticated functionality.

## Build and start

`Dockerfile.vercel` uses Ruby 3.4.12, installs production gems, precompiles assets, and starts Rails through Puma. Puma uses `PORT` from the runtime and otherwise falls back to 3000.

Vercel or the container platform must route HTTP traffic to the container PORT. Health endpoints are `/up`, `/health`, `/health/ready`, and `/health/live`; HTTPS redirect excludes these paths.

## Verification

After deployment:

1. Confirm `/health/ready` reports database readiness.
2. Confirm assets and public pages load over HTTPS.
3. Confirm login, logout, sessions, and OAuth callback behavior.
4. Test Cloudinary uploads and private media access.
5. Test SMTP delivery using a non-production recipient.
6. Review container logs and Rails host authorization failures.

If Vercel Container Runtime does not support this Rails image or the expected container routing, do not substitute `api/index.rb`. Host the Rails container on a Rails-compatible platform and configure Vercel rewrites to that backend.
