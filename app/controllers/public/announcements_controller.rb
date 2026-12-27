module Public
  class AnnouncementsController < ApplicationController
    def index
      @announcements = Announcement.publicly_visible.order_by(published_at: :desc).to_a
    end

    def show
      criteria = Announcement.publicly_visible
      @announcement = if BSON::ObjectId.legal?(params[:id])
        criteria.where(id: params[:id]).first
      else
        criteria.where(slug: params[:id]).first
      end
      head :not_found unless @announcement
    end
  end
end
