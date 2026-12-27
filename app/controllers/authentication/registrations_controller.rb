module Authentication
  class RegistrationsController < ApplicationController
    layout "authentication"

    def new
      @account_type = %w[participant organization judge].include?(params[:account_type]) ? params[:account_type] : nil
    end

    def create
      result = RegistrationService.call(
        attributes: registration_params.to_h.symbolize_keys,
        ip_address: request.remote_ip
      )
      unless result.success?
        Rails.logger.warn("Registration rejected (#{result.code})")
        requested_role = registration_params[:account_type]
        @account_type = requested_role if %w[participant organization judge].include?(requested_role)
        flash.now[:alert] = registration_error(result.code)
        render :new, status: result.code == :rate_limited ? :too_many_requests : :unprocessable_content
        return
      end

      session[:pending_registration_id] = result.value.id.to_s
      redirect_to verify_email_path, notice: "Check your inbox for your verification code."
    end

    def account_type
      @account_type = %w[participant organization judge].include?(params[:account_type]) ? params[:account_type] : nil
    end

    def success
      unless session.delete(:registration_complete) && current_user
        redirect_to register_path, alert: "Complete email verification to finish creating your account."
      end
    end

    private

    def registration_params
      params.permit(:full_name, :email, :password, :password_confirmation, :account_type, :terms_accepted)
    end

    def registration_error(code)
      case code
      when :rate_limited then "Too many registration attempts. Please wait and try again."
      when :delivery_unavailable then "Email delivery is not configured, so registration cannot be completed yet."
      when :delivery_failed then "We couldn't send the verification email. Please try again later."
      when :invalid_role then "Choose a valid account type to continue."
      else "Please check your details, password, and agreement to the terms."
      end
    end
  end
end
