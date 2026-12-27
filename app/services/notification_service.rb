class NotificationService
  def self.notify(user:, type:, title:, body:, record: nil, action_url: nil, deduplication_key: nil)
    return unless user

    notification = Notification.create!(
      user: user,
      notification_type: type,
      title: title,
      body: body,
      related_type: record&.class&.name,
      related_id: record&.id,
      action_url: action_url,
      deduplication_key: deduplication_key,
      delivery_status: "queued"
    )
    if AuthenticationMailer.delivery_configured?
      NotificationDeliveryJob.perform_later(notification.id.to_s)
    else
      notification.update!(delivery_status: "not_configured")
    end
    notification
  rescue Mongo::Error::OperationFailure => error
    raise unless deduplication_key.present? && error.code == 11_000

    Notification.where(deduplication_key: deduplication_key).first || raise
  end
end
