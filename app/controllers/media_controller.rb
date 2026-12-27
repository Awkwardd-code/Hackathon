class MediaController < ApplicationController
  PURPOSE_ROLES = {
    "profile_image" => User::ROLES,
    "organization_logo" => %w[organization administrator],
    "hackathon_cover" => %w[organization administrator],
    "hackathon_logo" => %w[organization administrator],
    "hackathon_thumbnail" => %w[organization administrator],
    "announcement_image" => %w[organization administrator],
    "team_logo" => %w[participant],
    "project_cover" => %w[participant],
    "project_image" => %w[participant],
    "project_document" => %w[participant],
    "registration_document" => %w[participant]
  }.freeze

  ERROR_RESPONSES = {
    owner_required: [ :unauthorized, "Sign in before uploading an image." ],
    role_not_permitted: [ :forbidden, "Your account cannot upload an image for this purpose." ],
    forbidden: [ :forbidden, "You cannot delete this image." ],
    asset_in_use: [ :conflict, "This file is still attached to a saved record." ],
    not_found: [ :not_found, "The image could not be found." ],
    invalid_file: [ :unprocessable_content, "Choose a non-empty file." ],
    file_too_large: [ :payload_too_large, "Images must be 5 MB or smaller; PDF documents must be 10 MB or smaller." ],
    invalid_purpose: [ :unprocessable_content, "This image upload purpose is not supported." ],
    invalid_content_type: [ :unprocessable_content, "Upload a valid PNG, JPEG, WebP image, or PDF document for an approved purpose." ],
    cloudinary_not_configured: [ :service_unavailable, "Image uploads are not configured yet." ],
    upload_failed: [ :bad_gateway, "The image could not be uploaded. Please try again." ],
    delete_failed: [ :bad_gateway, "The image could not be deleted. Please try again." ]
  }.freeze

  def create
    purpose = params[:purpose].to_s
    return render_error(:invalid_purpose) unless PURPOSE_ROLES.key?(purpose)
    return render_error(:role_not_permitted) unless PURPOSE_ROLES.fetch(purpose).include?(current_user.role)

    result = Media::UploadService.call(file: params[:file], owner: current_user, purpose:)
    return render_error(result.code) unless result.success?

    render json: {
      success: true,
      id: result.asset.id.to_s,
      secure_url: result.asset.resource_type == "image" ? result.asset.secure_url : nil,
      url: result.asset.resource_type == "raw" ? media_file_path(result.asset.id) : result.asset.secure_url,
      public_id: result.asset.public_id,
      purpose: result.asset.purpose,
      resource_type: result.asset.resource_type,
      format: result.asset.format,
      bytes: result.asset.bytes,
      width: result.asset.width,
      height: result.asset.height
    }, status: :created
  end

  def show
    return head :not_found unless BSON::ObjectId.legal?(params[:id])

    asset = MediaAsset.where(id: params[:id]).first
    return head :not_found unless asset && MediaAccessService.allowed?(asset:, user: current_user)
    return redirect_to(asset.secure_url, allow_other_host: true) if asset.resource_type == "image"
    return head :service_unavailable if ENV["CLOUDINARY_URL"].blank?

    Cloudinary.config_from_url(ENV.fetch("CLOUDINARY_URL"))
    download_url = Cloudinary::Utils.private_download_url(
      asset.public_id,
      asset.format,
      type: :authenticated,
      resource_type: :raw,
      attachment: true,
      expires_at: 10.minutes.from_now
    )
    redirect_to download_url, allow_other_host: true
  end

  def destroy
    return render_error(:not_found) unless BSON::ObjectId.legal?(params[:id])

    asset = MediaAsset.where(id: params[:id]).first
    return render_error(:not_found) unless asset

    result = Media::UploadService.destroy(asset:, owner: current_user)
    return render_error(result.code) unless result.success?

    head :no_content
  end

  private

  def render_error(code)
    status, message = ERROR_RESPONSES.fetch(code, [ :unprocessable_content, "The file could not be uploaded." ])
    render json: { error: code, message: }, status:
  end
end
