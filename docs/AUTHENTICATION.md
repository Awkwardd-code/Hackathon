# Authentication

NEXORA uses the existing Rails controllers, Mongoid user records, BCrypt password hashing, and persisted authentication sessions. Passwords are not stored in browser storage. Session bearer values and reset/verification tokens are stored as digests in MongoDB.

## Account flows

- Email/password registration first creates a time-limited pending registration and sends a one-time verification code.
- Verification codes are generated securely, stored as digests, expire after the configured interval (default five minutes), and have attempt/resend limits.
- Participant accounts activate after email verification. Organization and judge accounts remain pending approval.
- Password reset messages avoid disclosing whether an address belongs to an account. Reset tokens are one-time and expire.
- Password changes invalidate existing sessions and remember-me tokens.

Configure SMTP before enabling production registration or recovery. Use `bundle exec rake smtp:verify TEST_EMAIL=you@example.com` to attempt an actual delivery to an address you explicitly choose.

## Sessions and access

The default server-side session lifetime is seven days. Session records retain a token digest, expiration, revocation, user-agent, and coarse device class. Remember-me tokens have a fixed maximum lifetime (default 30 days) and cannot extend beyond their original expiry when rotated. Logout revokes the current session; account security controls can revoke sessions. The cookie is HttpOnly, SameSite=Lax, and Secure in production; production requests are redirected to HTTPS.

Role checks are applied server-side by the application controller. Organization data is filtered by owner, judge records by judge association, participant records by user/team membership, and admin routes require the administrator role. Verify new write endpoints with cross-role request specs before release.

See [Google OAuth](./GOOGLE_OAUTH.md) for external sign-in setup and [security](./SECURITY.md) for limitations.
