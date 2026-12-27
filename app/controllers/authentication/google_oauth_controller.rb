module Authentication
  class GoogleOAuthController < ApplicationController
    def callback
      result = GoogleOAuthService.authenticate(
        auth: request.env["omniauth.auth"],
        ip_address: request.remote_ip
      )
      unless result.success?
        Rails.logger.warn("Google OAuth callback rejected (#{result.code})")
        redirect_to login_path, alert: oauth_error(result.code)
        return
      end

      user = result.value
      unless create_authenticated_session(user)
        redirect_to login_path, alert: "We could not sign you in right now. Please try again."
        return
      end

      if user.account_status == "pending_approval"
        redirect_to authentication_account_approval_pending_path
      else
        redirect_to dashboard_path_for(user)
      end
    end

    def failure
      Rails.logger.warn("Google OAuth provider failure (#{request.env["omniauth.error"]&.class || "unknown"})")
      redirect_to login_path, alert: "Google sign-in was not completed. You can sign in with your email instead."
    end

    private

    def oauth_error(code)
      case code
      when :provider_unavailable then "Google sign-in is not configured for this app."
      when :unverified_email then "Google could not confirm your email address."
      when :account_link_required then "An account already uses that email. Sign in with your password before linking Google."
      when :identity_conflict then "A different Google account is already linked to this NEXORA account."
      when :invalid_account then "This account is not currently eligible to sign in."
      else "Google sign-in could not be completed. Please try again."
      end
    end
  end
end
