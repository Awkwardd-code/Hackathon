# Email configuration

Set `MAILER_FROM_ADDRESS`, `SMTP_ADDRESS`, and `SMTP_PORT`. If SMTP authentication is required, also set `SMTP_USERNAME` and `SMTP_PASSWORD`; optional settings are `SMTP_DOMAIN` and `SMTP_AUTHENTICATION` (defaults to `plain`). Keep all credentials in deployment secrets or ignored `.env`.

Development does not require SMTP. Test always uses Rails' in-memory `:test` mail delivery, even if a developer's `.env` contains SMTP credentials. Production registration requires configured delivery; delivery failures are logged by exception class without message content, tokens, or credentials.

## Safe real delivery check

After verifying the recipient is yours, run:

```powershell
bundle exec rake smtp:verify TEST_EMAIL=you@example.com
```

This sends an actual message. It requires an explicit valid recipient and SMTP configuration, and reports whether the SMTP server accepted the message. It does not claim inbox placement or deliverability.

Mailer templates provide HTML and plain-text versions for verification, password reset, and password-change notifications. Those messages and their delivery have not been externally verified unless the explicit command above succeeds.
