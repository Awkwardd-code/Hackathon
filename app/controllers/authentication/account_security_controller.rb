module Authentication
  class AccountSecurityController < ApplicationController
    layout "authentication"
    before_action :require_authenticated_user

    def show
      @sessions = current_user.authentication_sessions
        .where(revoked_at: nil)
        .where(:expires_at.gt => Time.current)
        .order_by(last_activity_at: :desc)
    end

    def destroy_session
      authentication_session = current_user.authentication_sessions.where(id: params[:id], revoked_at: nil).first
      return redirect_to authentication_account_security_path, alert: "That session could not be found." unless authentication_session

      current_session = session[:authentication_session_id].to_s == authentication_session.id.to_s
      SessionService.revoke(authentication_session, ip_address: request.remote_ip)
      if current_session
        revoke_remember_cookie
        reset_session
        redirect_to login_path, notice: "That session has been signed out."
      else
        redirect_to authentication_account_security_path, notice: "The selected session has been signed out."
      end
    end

    def destroy_other_sessions
      SessionService.revoke_all(user: current_user, ip_address: request.remote_ip)
      revoke_remember_cookie
      reset_session
      redirect_to login_path, notice: "All sessions have been signed out. Please sign in again."
    end

    private

    def require_authenticated_user
      return if current_user

      redirect_to login_path, alert: "Please sign in to manage account security."
    end
  end
end
