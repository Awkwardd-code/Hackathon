# Security and deployment notes

## Implemented safeguards

- BCrypt password hashing, Rails CSRF protection, Rails-compatible OmniAuth CSRF verification, and POST-only OAuth initiation.
- Hashed authentication session, reset, verification, remember-me, and rate-limit tokens.
- HttpOnly session cookie, SameSite=Lax, Secure in production, and session rotation after login.
- Server-side account status and role checks; organization/judge workspaces are scoped to current-user associations.
- Strong parameters on authentication/profile changes and reason-required admin role/status changes.
- Image size/content validation, upload purpose restrictions, owner-scoped media records, and error handling without credentials.
- Production-only validation for database URL, HTTPS app URL, and partially configured optional providers.

## Operational requirements

- Rotate any credentials previously pasted into chats or committed. Store secrets only in ignored local environment files or a managed secret store.
- Use HTTPS in production, restrict database network access, use a separate test database, run Mongoid index creation during deployment, and back up MongoDB using an operator-controlled process.
- Register exact Google callback URLs, configure SMTP and Cloudinary only when needed, and test each real integration separately.
- Keep Rails and gem security updates current. Do not expose development exception pages in production.

The current audit is not a penetration test or certification. No centralized error monitoring, backup/restore automation, full admin permission matrix, verified support inbox, or complete platform-wide audit trail is configured. New write endpoints still require explicit cross-role and ownership coverage.
