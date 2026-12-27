module Organizations
  class AnnouncementsController < ApplicationController
    before_action :set_organization
    before_action :set_announcement, only: %i[update destroy]
    before_action :rate_limit_creation, only: :create

    def create
      return head :forbidden unless @organization.can_manage?(current_user)

      @announcement = @organization.announcements.new
      assign_attributes
      save_announcement
    end

    def update
      return head :forbidden unless @organization.can_manage?(current_user)

      was_unpublished = @announcement.published_at.blank?
      assign_attributes
      publish_announcement if was_unpublished && params.dig(:announcement, :publish).to_s == "1"
      save_announcement
    end

    def destroy
      return head :forbidden unless @organization.can_manage?(current_user)

      @announcement.destroy!
      redirect_to "/organization/announcements", notice: "Announcement deleted."
    end

    private

    def set_organization
      @organization = Organization.for_user(current_user).first
      head :not_found unless @organization
    end

    def set_announcement
      return if performed? || !@organization
      return head :not_found unless BSON::ObjectId.legal?(params[:id])

      @announcement = @organization.announcements.where(id: params[:id]).first
      head :not_found unless @announcement
    end

    def rate_limit_creation
      allowed = Authentication::RateLimiter.allow?(
        key: "organization_announcement:#{@organization.id}:#{current_user.id}",
        limit: 30,
        window: 1.hour
      )
      head :too_many_requests unless allowed
    end

    def assign_attributes
      attributes = params.require(:announcement).permit(:title, :body, :hackathon_id, :visibility, :publish)
      @announcement.assign_attributes(
        title: attributes[:title],
        body: attributes[:body],
        visibility: attributes[:visibility].presence || "public"
      )
      if attributes[:hackathon_id].present?
        return head :not_found unless BSON::ObjectId.legal?(attributes[:hackathon_id])
        hackathon = @organization.hackathons.where(id: attributes[:hackathon_id]).first
        return head :not_found unless hackathon

        @announcement.hackathon = hackathon
      else
        @announcement.hackathon = nil
      end
    end

    def publish_announcement
      if @announcement.hackathon && @announcement.hackathon.status != "published"
        @announcement.errors.add(:base, "An announcement can only be published for a published hackathon.")
        return
      end

      @announcement.published_at = Time.current
    end

    def save_announcement
      return if performed?
      return redirect_to("/organization/announcements", alert: @announcement.errors.full_messages.to_sentence) if @announcement.errors.any?

      notify = @announcement.published_at.present? && (!@announcement.persisted? || @announcement.published_at_changed?)
      @announcement.save!
      notify_organization if notify
      redirect_to "/organization/announcements", notice: "Announcement saved."
    rescue Mongoid::Errors::Validations => error
      redirect_to "/organization/announcements", alert: error.document.errors.full_messages.to_sentence
    end

    def notify_organization
      recipients = [ @organization.owner ] + @organization.memberships.map(&:user)
      recipients.compact.uniq(&:id).each do |recipient|
        NotificationService.notify(
          user: recipient,
          type: "announcement_published",
          title: "Announcement published",
          body: @announcement.title,
          record: @announcement,
          action_url: "/organization/announcements"
        )
      end
    end
  end
end
