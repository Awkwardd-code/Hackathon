module DashboardWorkspacesHelper
  def dashboard_external_url(value)
    uri = URI.parse(value.to_s)
    return unless %w[http https].include?(uri.scheme) && uri.host.present? && uri.userinfo.blank?

    uri.to_s
  rescue URI::InvalidURIError
    nil
  end
end
