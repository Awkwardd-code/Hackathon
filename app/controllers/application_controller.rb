class ApplicationController < ActionController::Base
  before_action :authorize_controller_access

  helper_method :current_user, :dashboard_path_for

  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  def current_user
    return @current_user if defined?(@current_user)

    @current_user = user_from_authentication_session || restore_remembered_user
  end

  def create_authenticated_session(user, remember_me: false)
    result = Authentication::SessionService.create(
      user: user,
      ip_address: request.remote_ip,
      user_agent: request.user_agent,
      remember_me: remember_me
    )
    return false unless result.success?

    revoke_remember_cookie
    reset_session
    session_data = result.value
    session[:authentication_session_id] = session_data[:authentication_session].id.to_s
    session[:authentication_session_token] = session_data[:token]
    session[:authentication_session_version] = user.session_version
    write_remember_cookie(session_data) if remember_me
    @current_user = user
    true
  end

  def revoke_current_authentication_session
    Authentication::SessionService.revoke(current_authentication_session, ip_address: request.remote_ip)
    revoke_remember_cookie
    reset_session
    @current_user = nil
  end

  def dashboard_path_for(user)
    case user.role
    when "organization" then organization_dashboard_path
    when "judge" then judge_dashboard_path
    when "administrator" then admin_root_path
    else dashboard_root_path
    end
  end

  private

  def authorize_controller_access
    required_role = role_required_for_controller
    return unless required_role

    unless current_user
      session[:return_to] = request.fullpath if request.get? && safe_local_path?(request.fullpath)
      redirect_to login_path, alert: "Please sign in to continue."
      return
    end

    if current_user.account_status == "pending_approval"
      redirect_to authentication_account_approval_pending_path
    elsif required_role != "authenticated" && current_user.role != required_role
      head :forbidden
    end
  end

  def role_required_for_controller
    path = controller_path
    return "authenticated" if path == "media"
    return "participant" if path.start_with?("participant/")
    return "organization" if path.start_with?("organizations/")
    return "judge" if path.start_with?("judging/")
    return "administrator" if path.start_with?("admin/")
    "participant" if %w[teams team_members submissions].include?(path)
  end

  def user_from_authentication_session
    session_id = session[:authentication_session_id].to_s
    token = session[:authentication_session_token].to_s
    return if !BSON::ObjectId.legal?(session_id) || token.blank?

    authentication_session = AuthenticationSession.where(
      id: session_id,
      token_digest: Authentication::Cryptography.digest(token),
      revoked_at: nil
    ).where(:expires_at.gt => Time.current).first
    return unless authentication_session

    user = authentication_session.user
    return unless user&.authenticated_status?
    return unless authentication_session.session_version == user.session_version

    if authentication_session.last_activity_at.nil? || authentication_session.last_activity_at < 5.minutes.ago
      authentication_session.update!(last_activity_at: Time.current)
    end
    user
  end

  def restore_remembered_user
    raw_token = cookies.encrypted[:nexora_remember]
    return if raw_token.blank?

    remember_token = RememberToken.where(
      token_digest: Authentication::Cryptography.digest(raw_token),
      revoked_at: nil
    ).where(:expires_at.gt => Time.current).first
    return delete_remember_cookie unless remember_token

    user = remember_token.user
    unless user&.authenticated_status?
      remember_token.update!(revoked_at: Time.current)
      delete_remember_cookie
      return
    end

    unless remember_token.session_version == user.session_version
      remember_token.update!(revoked_at: Time.current)
      delete_remember_cookie
      return
    end

    remember_me_expires_at = remember_token.family_expires_at || remember_token.expires_at
    return delete_remember_cookie if remember_me_expires_at <= Time.current

    consumed = RememberToken.where(
      id: remember_token.id,
      token_digest: Authentication::Cryptography.digest(raw_token),
      session_version: user.session_version,
      revoked_at: nil
    ).where(:expires_at.gt => Time.current).update_all(
      revoked_at: Time.current,
      last_used_at: Time.current
    )
    return delete_remember_cookie if consumed.zero?

    result = Authentication::SessionService.create(
      user: user,
      ip_address: request.remote_ip,
      user_agent: request.user_agent,
      remember_me: true,
      remember_me_expires_at: remember_me_expires_at
    )
    return unless result.success?

    reset_session
    session_data = result.value
    session[:authentication_session_id] = session_data[:authentication_session].id.to_s
    session[:authentication_session_token] = session_data[:token]
    session[:authentication_session_version] = user.session_version
    write_remember_cookie(session_data)
    user
  end

  def current_authentication_session
    session_id = session[:authentication_session_id].to_s
    token = session[:authentication_session_token].to_s
    return unless BSON::ObjectId.legal?(session_id) && token.present?

    AuthenticationSession.where(
      id: session_id,
      token_digest: Authentication::Cryptography.digest(token),
      revoked_at: nil
    ).where(:expires_at.gt => Time.current).first
  end

  def write_remember_cookie(session_data)
    remember_token = session_data[:remember_token]
    raw_token = session_data[:raw_remember_token]
    return unless remember_token && raw_token

    cookies.encrypted[:nexora_remember] = {
      value: raw_token,
      expires: remember_token.expires_at,
      httponly: true,
      secure: Rails.env.production? || request.ssl?,
      same_site: :lax
    }
  end

  def revoke_remember_cookie
    raw_token = cookies.encrypted[:nexora_remember]
    if raw_token.present?
      RememberToken.where(
        token_digest: Authentication::Cryptography.digest(raw_token),
        revoked_at: nil
      ).update_all(revoked_at: Time.current)
    end
    delete_remember_cookie
  end

  def delete_remember_cookie
    cookies.delete(
      :nexora_remember,
      path: "/",
      httponly: true,
      secure: Rails.env.production? || request.ssl?,
      same_site: :lax
    )
  end

  def safe_local_path?(path)
    value = path.to_s
    value.start_with?("/") &&
      !value.start_with?("//") &&
      !value.match?(/[\r\n\\]/)
  end
end
