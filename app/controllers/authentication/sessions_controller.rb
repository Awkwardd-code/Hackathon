module Authentication
  class SessionsController < ApplicationController
    layout "authentication"

    def new
      redirect_to(dashboard_path_for(current_user)) if current_user
    end

    def create
      result = AuthenticationService.authenticate(
        email: params[:email],
        password: params[:password],
        ip_address: request.remote_ip
      )
      unless result.success?
        Rails.logger.warn("Password sign-in rejected (#{result.code})")
        @email = params[:email].to_s
        flash.now[:alert] = login_error(result.code)
        render :new, status: :unprocessable_content
        return
      end

      destination = safe_destination(session[:return_to])
      session.delete(:return_to)
      unless create_authenticated_session(result.value, remember_me: params[:remember_me] == "1")
        @email = params[:email].to_s
        flash.now[:alert] = "We could not sign you in right now. Please try again."
        render :new, status: :service_unavailable
        return
      end

      if result.value.account_status == "pending_approval"
        redirect_to authentication_account_approval_pending_path
      else
        redirect_to destination || dashboard_path_for(result.value)
      end
    end

    def verify_email
      @pending_registration = pending_registration_from_session
      return if @pending_registration

      redirect_to register_path, alert: "Start by creating your account."
    end

    def verify_email_create
      @pending_registration = pending_registration_from_session
      unless @pending_registration
        redirect_to register_path, alert: "Your verification session has expired. Please register again."
        return
      end

      result = Authentication::EmailVerificationService.verify(
        pending_registration: @pending_registration,
        code: params[:code].presence || params[:code_characters]&.join,
        ip_address: request.remote_ip
      )
      unless result.success?
        flash.now[:alert] = verification_error(result.code)
        render :verify_email, status: :unprocessable_content
        return
      end

      user = result.value
      session.delete(:pending_registration_id)
      unless create_authenticated_session(user)
        return redirect_to login_path, alert: "Your email is verified. Please sign in to continue."
      end

      session[:registration_complete] = true
      redirect_to registration_success_path
    end

    def resend_verification
      pending_registration = pending_registration_from_session
      unless pending_registration
        redirect_to register_path, alert: "Your verification session has expired. Please register again."
        return
      end

      result = Authentication::EmailVerificationService.resend(
        pending_registration: pending_registration,
        ip_address: request.remote_ip
      )
      if result.success?
        redirect_to verify_email_path, notice: "A new verification code has been sent."
      else
        redirect_to verify_email_path, alert: verification_error(result.code)
      end
    end

    def approval_pending
      redirect_to login_path unless current_user&.account_status == "pending_approval"
    end

    def destroy
      revoke_current_authentication_session
      redirect_to root_path, notice: "You have been signed out."
    end

    private

    def pending_registration_from_session
      id = session[:pending_registration_id].to_s
      return unless BSON::ObjectId.legal?(id)

      PendingRegistration.where(id: id).where(:expires_at.gt => Time.current).first
    end

    def login_error(code)
      case code
      when :rate_limited then "Too many sign-in attempts. Please wait and try again."
      else "The email or password is incorrect, or the account is not ready to sign in."
      end
    end

    def verification_error(code)
      case code
      when :invalid_code then "That code isn't correct. Check it and try again."
      when :attempt_limit then "Too many incorrect codes. Request a new code to continue."
      when :cooldown then "Please wait before requesting another code."
      when :resend_limit then "You've reached the resend limit. Please register again."
      when :rate_limited then "Too many verification attempts. Please wait before trying again."
      when :delivery_unavailable then "Email delivery is not configured, so a code cannot be sent right now."
      when :delivery_failed then "We couldn't send the email. Please try again later."
      else "That verification code has expired. Request a new code to continue."
      end
    end

    def safe_destination(candidate)
      candidate if safe_local_path?(candidate)
    end
  end
end
