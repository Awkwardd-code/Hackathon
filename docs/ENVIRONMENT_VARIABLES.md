# Environment variables

Copy `.env.example` to `.env` for local development. Never commit `.env`, keys, or real credentials.

| Variable | Purpose |
| --- | --- |
| `MONGODB_URI` | Development/production MongoDB connection URI; the URI path selects the database. Required in production. |
| `MONGODB_TEST_URI` | Test-only MongoDB URI; database name must end in `test` and must not resolve to the same hosts/database as `MONGODB_URI`. |
| `APP_BASE_URL` | Absolute app URL used for generated links and Google callback host validation; production must use HTTPS. |
| `GOOGLE_CLIENT_ID` | Optional Google OAuth client ID. |
| `GOOGLE_CLIENT_SECRET` | Optional Google OAuth client secret. |
| `GOOGLE_REDIRECT_URI` | Optional exact callback URL, `/auth/google_oauth2/callback`. |
| `MAILER_FROM_ADDRESS` | Sender address used by Rails mailers. |
| `SMTP_ADDRESS`, `SMTP_PORT` | SMTP host and port. |
| `SMTP_USERNAME`, `SMTP_PASSWORD` | Optional SMTP authentication credentials. |
| `SMTP_DOMAIN`, `SMTP_AUTHENTICATION` | Optional SMTP HELO domain and authentication mode. |
| `CLOUDINARY_URL` | Optional Cloudinary connection URL used by the shared media service. |
| `SECRET_KEY_BASE` | Rails production cookie/session encryption secret when not supplied by encrypted Rails credentials. |
| `RAILS_MASTER_KEY` | Rails key for encrypted credentials, if used by the deployment. |
| `SESSION_DURATION_DAYS` | Server-side session lifetime (default 7). |
| `REMEMBER_ME_DURATION_DAYS` | Remember-me token lifetime (default 30). |
| `VERIFICATION_CODE_LENGTH`, `VERIFICATION_CODE_EXPIRY_MINUTES`, `VERIFICATION_MAX_ATTEMPTS`, `VERIFICATION_RESEND_COOLDOWN_SECONDS`, `VERIFICATION_MAX_RESENDS`, `PENDING_REGISTRATION_EXPIRY_MINUTES` | Email verification and pending-registration limits. |
| `PASSWORD_RESET_EXPIRY_MINUTES` | Password reset token lifetime. |
| `LOGIN_RATE_LIMIT`, `LOGIN_RATE_WINDOW_MINUTES`, `LOGIN_LOCKOUT_ATTEMPTS`, `LOGIN_LOCKOUT_MINUTES`, `PASSWORD_RESET_RATE_LIMIT`, `REGISTRATION_RATE_LIMIT` | Authentication request limits. |
| `ADMIN_BOOTSTRAP_ENABLED` | Temporary explicit gate for the administrator bootstrap task. |
| `RAILS_SERVE_STATIC_FILES`, `RAILS_LOG_LEVEL`, `RAILS_MAX_THREADS`, `PORT`, `PIDFILE` | Rails/Puma deployment runtime settings. |

`MONGODB_DATABASE`, `GOOGLE_CALLBACK_URL`, `DEFAULT_FROM_EMAIL`, `SUPPORT_EMAIL`, `CLOUDINARY_CLOUD_NAME`, `CLOUDINARY_API_KEY`, `CLOUDINARY_API_SECRET`, `APP_HOST`, `APP_PROTOCOL`, and `SESSION_SECRET` are not independent settings in this application; use the names above rather than configuring competing sources.

Production validation reports invalid variable names and configuration categories only; it does not print secret values.
