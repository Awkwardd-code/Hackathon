module Admin
  class BaseController < ApplicationController
    layout "admin_dashboard"

    helper Admin::WorkspaceHelper

    before_action :set_admin_workspace

    private

    def set_admin_workspace
      @admin_navigation_groups = Admin::WorkspaceHelper::NAVIGATION_GROUPS
      @admin_notification_count = Notification.where(user_id: current_user.id, read: false).count
      @admin_notifications = Notification.where(user_id: current_user.id).order_by(created_at: :desc).limit(5).to_a
    end
  end
end
