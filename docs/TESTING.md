# Testing and verification

Run the automated suite:

```powershell
bundle exec rspec
bundle exec rubocop
bundle exec rails routes
```

Tests use `MONGODB_TEST_URI` and the app rejects an exact test/development MongoDB host-and-database collision. Never point tests at production data. Database-backed tests should use the disposable test database only.

Health checks:

```powershell
curl.exe -i http://localhost:3000/health/live
curl.exe -i http://localhost:3000/health/ready
```

The readiness response reports required MongoDB availability and optional integration configuration without exposing credentials. `configured_not_verified` means only that configuration is present.

## Integration status for this implementation

- **MongoDB:** Actual ping succeeded during the audit. Existing application persistence paths are Mongoid-backed; no destructive data tests were run.
- **Google OAuth:** **BLOCKED** for complete verification by Google's `redirect_uri_mismatch` response. Register the exact callback in Google Cloud Console and complete an authorized browser consent/callback flow.
- **SMTP:** **CONFIGURED BUT NOT VERIFIED**. A real delivery requires an explicitly chosen recipient and `bundle exec rake smtp:verify TEST_EMAIL=...`.
- **Cloudinary:** **BLOCKED** because `CLOUDINARY_URL` is not configured. Upload and deletion tests use doubles only.
- **Sessions:** Service and request behavior is covered by automated tests; no manual multi-device real-user session test was performed in this audit.

Mocked specs prove local code behavior only. Update this report after separately completing each external integration check.
