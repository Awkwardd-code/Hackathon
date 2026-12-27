require "marcel"

module Media
  class UploadService
    MAX_IMAGE_SIZE = 5.megabytes
    MAX_FILE_SIZE = MAX_IMAGE_SIZE
    MAX_DOCUMENT_SIZE = 10.megabytes
    ALLOWED_CONTENT_TYPES = %w[image/jpeg image/png image/webp].freeze
    ALLOWED_DOCUMENT_CONTENT_TYPES = %w[application/pdf].freeze

    Result = Struct.new(:success, :code, :asset, keyword_init: true) do
      def success?
        success
      end

      def self.success(asset:)
        new(success: true, code: :ok, asset: asset)
      end

      def self.failure(code:)
        new(success: false, code: code)
      end
    end

    def self.call(file:, owner:, purpose:)
      new(file:, owner:, purpose:).call
    end

    def self.destroy(asset:, owner:)
      return Result.failure(code: :owner_required) unless owner&.persisted?
      return Result.failure(code: :invalid_asset) unless asset&.persisted?
      return Result.failure(code: :forbidden) unless asset.user_id == owner.id || owner.role == "administrator"
      return Result.failure(code: :asset_in_use) if asset_referenced?(asset)
      return Result.failure(code: :cloudinary_not_configured) if ENV["CLOUDINARY_URL"].blank?

      Cloudinary.config_from_url(ENV.fetch("CLOUDINARY_URL"))
      result = Cloudinary::Uploader.destroy(
        asset.public_id,
        resource_type: asset.resource_type,
        type: asset.resource_type == "raw" ? "authenticated" : "upload",
        invalidate: true
      )
      return Result.failure(code: :delete_failed) unless %w[ok not\ found].include?(result["result"])

      asset.destroy!
      Result.success(asset:)
    rescue Cloudinary::Api::Error => error
      Rails.logger.error("Cloudinary deletion failed (#{error.class})")
      Result.failure(code: :delete_failed)
    end

    def self.asset_referenced?(asset)
      case asset.purpose
      when "team_logo"
        Team.where(logo_media_id: asset.id).exists?
      when "project_cover"
        Project.where(cover_media_id: asset.id).exists?
      when "project_image"
        Project.where(:image_media_ids.in => [ asset.id ]).exists?
      when "project_document"
        Project.where(:document_media_ids.in => [ asset.id ]).exists?
      when "registration_document"
        Registration.where(:document_media_ids.in => [ asset.id ]).exists?
      when "organization_logo"
        Organization.where(logo_media_id: asset.id).exists?
      when "hackathon_cover"
        Hackathon.where(cover_media_id: asset.id).exists?
      when "hackathon_logo"
        Hackathon.where(logo_media_id: asset.id).exists?
      when "hackathon_thumbnail"
        Hackathon.where(thumbnail_media_id: asset.id).exists?
      else
        false
      end
    end
    private_class_method :asset_referenced?

    def initialize(file:, owner:, purpose:)
      @file = file
      @owner = owner
      @purpose = purpose.to_s
    end

    def call
      return Result.failure(code: :owner_required) unless @owner&.persisted?
      return Result.failure(code: :invalid_file) unless uploaded_file?
      return Result.failure(code: :file_too_large) if @file.size > max_file_size
      return Result.failure(code: :invalid_purpose) unless MediaAsset::PURPOSES.include?(@purpose)
      return Result.failure(code: :invalid_content_type) unless valid_content_type?
      return Result.failure(code: :cloudinary_not_configured) if ENV["CLOUDINARY_URL"].blank?

      Cloudinary.config_from_url(ENV.fetch("CLOUDINARY_URL"))
      document = document_purpose?
      upload = Cloudinary::Uploader.upload(
        @file.tempfile.path,
        folder: "nexora/#{@purpose}/#{@owner.id}",
        resource_type: document ? "raw" : "image",
        type: document ? "authenticated" : "upload",
        use_filename: false,
        unique_filename: true,
        overwrite: false,
        allowed_formats: document ? %w[pdf] : %w[jpg jpeg png webp]
      )
      persist_asset(upload)
    rescue Cloudinary::Api::Error => error
      Rails.logger.error("Cloudinary upload failed (#{error.class})")
      Result.failure(code: :upload_failed)
    end

    private

    def uploaded_file?
      @file.respond_to?(:tempfile) && @file.tempfile.respond_to?(:path) && @file.size.positive?
    end

    def max_file_size
      document_purpose? ? MAX_DOCUMENT_SIZE : MAX_IMAGE_SIZE
    end

    def document_purpose?
      %w[project_document registration_document].include?(@purpose)
    end

    def valid_content_type?
      @file.tempfile.rewind
      content_type = Marcel::MimeType.for(@file.tempfile, name: @file.original_filename)
      @file.tempfile.rewind
      allowed_types = document_purpose? ? ALLOWED_DOCUMENT_CONTENT_TYPES : ALLOWED_CONTENT_TYPES
      allowed_types.include?(content_type)
    end

    def persist_asset(upload)
      asset = MediaAsset.create!(
        user: @owner,
        purpose: @purpose,
        public_id: upload.fetch("public_id"),
        secure_url: upload.fetch("secure_url"),
        resource_type: upload.fetch("resource_type", "image"),
        format: upload["format"],
        bytes: upload.fetch("bytes", @file.size),
        width: upload["width"],
        height: upload["height"]
      )
      Result.success(asset:)
    rescue Mongoid::Errors::Validations
      begin
        Cloudinary::Uploader.destroy(
          upload.fetch("public_id"),
          resource_type: upload.fetch("resource_type", "image"),
          type: document_purpose? ? "authenticated" : "upload"
        )
      rescue Cloudinary::Api::Error => cleanup_error
        Rails.logger.error("Cloudinary orphan cleanup failed: #{cleanup_error.class}")
      end
      raise
    end
  end
end
