# Cloudinary

Set `CLOUDINARY_URL` in the deployment environment to enable the existing shared media service. Leave it blank to keep uploads disabled; the endpoint returns a service-unavailable response rather than simulating success.

The authenticated `POST /media` endpoint accepts profile images and role-authorized organization/hackathon images. The service checks file size, derives content type from file contents, limits image types to PNG/JPEG/WebP, uploads into an owner/purpose folder, and stores the secure URL, public ID, type, format, size, and dimensions in `MediaAsset`. Its structured response includes those fields for clients.

`DELETE /media/:id` removes only the asset owner’s image; administrators may remove any asset. The app requests Cloudinary invalidation and deletes the database record after Cloudinary reports success or that the remote image is already absent.

The UI previews a local selection while upload is in progress. It stores the media record ID only after the server confirms the upload; persistence to a user/profile/event still requires saving the associated form.

Automated tests use doubles. No real Cloudinary upload or deletion has been performed in this audit.
