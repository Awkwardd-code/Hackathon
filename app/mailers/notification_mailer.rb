class NotificationMailer < ApplicationMailer
  def notification(notification:)
    @notification = notification
    @action_url = if notification.action_url.present?
      URI.join(Authentication::Configuration.base_url.to_s, notification.action_url).to_s
    end
    mail(to: notification.user.email, subject: notification.title) do |format|
      format.text do
        body = notification.body.to_s
        body = "#{body}\n\nView: #{@action_url}" if @action_url
        render plain: body
      end
    end
  end
end
