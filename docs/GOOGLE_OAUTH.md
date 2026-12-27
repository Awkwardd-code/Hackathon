# Google OAuth

Google sign-in is optional. Set `GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET`, `GOOGLE_REDIRECT_URI`, and `APP_BASE_URL`; partial or invalid provider configuration disables local sign-in and fails production startup.

## Google Cloud Console

1. Create an OAuth 2.0 client with application type **Web application**.
2. Add the local origin `http://localhost:3000` to Authorized JavaScript origins if Google Console requires it for your configured client.
3. Add the exact Authorized redirect URI `http://localhost:3000/auth/google_oauth2/callback`.
4. Set `GOOGLE_REDIRECT_URI` to that exact URL and `APP_BASE_URL=http://localhost:3000` locally.
5. For production, register the exact HTTPS callback on the production host and set matching HTTPS `APP_BASE_URL` and `GOOGLE_REDIRECT_URI`.

Google rejects callback mismatches. Do not bypass its redirect validation. Never put client secrets in source or expose them in logs.

The Rails CSRF verifier protects the POST-only OmniAuth request phase. The callback validates the provider, UID, matching verified email fields, and account eligibility. Existing matching verified accounts may be linked only if they do not already have a different Google identity; missing profile fields may be populated without overwriting existing user data or roles. New accounts use the participant role. OAuth errors and denial return to login.

**Verification status:** OAuth configuration can be present while Google rejects the request. Only a real browser consent-and-callback flow using the registered client proves external OAuth works. Do not report it verified based on configuration or mocked specs.
