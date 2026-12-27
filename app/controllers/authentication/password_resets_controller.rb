module Authentication
  class PasswordResetsController < ApplicationController
    layout "authentication"

    def new; end

    def create
      result = Authentication::PasswordResetService.request(email: params[:email], ip_address: request.remote_ip)
      unless result.success?
        flash.now[:alert] = "Password recovery is temporarily unavailable because email delivery is not configured."
        render :new, status: :service_unavailable
        return
      end

      redirect_to forgot_password_path,
        notice: "If an eligible account matches that address, password reset instructions will be sent."
    end

    def edit
      @token = params[:token].to_s
      unless Authentication::PasswordResetService.valid_token?(@token)
        redirect_to forgot_password_path, alert: "That password reset link is invalid or expired."
      end
    end

    def update
      result = Authentication::PasswordResetService.reset(
        token: params[:token],
        password: params[:password],
        password_confirmation: params[:password_confirmation],
        ip_address: request.remote_ip
      )
      unless result.success?
        @token = params[:token].to_s
        flash.now[:alert] = reset_error(result.code)
        render :edit, status: :unprocessable_content
        return
      end

      redirect_to login_path, notice: "Your password has been changed. Please sign in with your new password."
    end

    private

    def reset_error(code)
      case code
      when :password_mismatch then "The passwords do not match."
      when :weak_password then "Use 8-72 characters with uppercase and lowercase letters, a number, and a symbol."
      when :invalid_account then "This account is not eligible for password recovery."
      else "That password reset link is invalid or expired. Request a new one."
      end
    end
  end
end
