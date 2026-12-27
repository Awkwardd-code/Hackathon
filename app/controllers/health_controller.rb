class HealthController < ActionController::API
  def show
    ready
  end

  def ready
    mongodb = mongodb_status
    dependencies = {
      mongodb: mongodb,
      smtp: optional_service_status(Authentication::Configuration.smtp_configured?),
      cloudinary: optional_service_status(ENV["CLOUDINARY_URL"].present?)
    }
    status = mongodb == "available" ? :ok : :service_unavailable

    render json: { status: status == :ok ? "ok" : "unavailable", dependencies: }, status:
  end

  def live
    render json: { status: "alive" }, status: :ok
  end

  private

  def mongodb_status
    Mongoid.default_client.database.command(ping: 1)
    "available"
  rescue Mongo::Error => error
    Rails.logger.warn("MongoDB readiness check failed (#{error.class})")
    "unavailable"
  end

  def optional_service_status(configured)
    configured ? "configured_not_verified" : "not_configured"
  end
end
