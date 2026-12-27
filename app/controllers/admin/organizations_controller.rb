module Admin
  class OrganizationsController < BaseController
    def index
      @page_title = "Organization Management"
      @page_description = "Review organization records and their linked hackathons."
      @active_page = "organizations"
      @query = params[:q].to_s.strip[0, 100]
      @status_options = Organization.distinct(:status).compact.sort
      @status_filter = @status_options.include?(params[:status]) ? params[:status] : nil
      criteria = Organization.all
      criteria = criteria.where(status: @status_filter) if @status_filter
      if @query.present?
        expression = Regexp.new(Regexp.escape(@query), Regexp::IGNORECASE)
        criteria = criteria.any_of({ name: expression }, { description: expression })
      end
      @organizations = criteria.order_by(created_at: :desc).limit(100).to_a
      @organization_count = Organization.count
      @pending_count = Organization.where(status: "pending").count
      @hackathon_counts = Hackathon.where(:organization_id.in => @organizations.map(&:id)).to_a.group_by(&:organization_id)
    end

    def show
      @organization = Organization.find(params[:id])
      @page_title = @organization.name
      @page_description = "Organization profile, verification decision, and associated hackathons."
      @active_page = "organizations"
      @hackathons = Hackathon.where(organization_id: @organization.id).order_by(created_at: :desc).limit(50).to_a
      @moderation_logs = OrganizationModerationLog.where(organization_id: @organization.id).order_by(created_at: :desc).limit(50).to_a
    end

    def approve
      moderate("approved")
    end

    def reject
      moderate("rejected", required_note: true)
    end

    private

    def moderate(status, required_note: false)
      organization = Organization.find(params[:id])
      note = params.permit(:note)[:note].to_s.strip
      return redirect_to(admin_organization_path(organization), alert: "A review note is required.") if required_note && note.blank?
      return redirect_to(admin_organization_path(organization), alert: "Only pending organizations can be reviewed.") unless organization.status == "pending"

      previous_status = organization.status
      updated = Organization.where(id: organization.id, status: previous_status).update_all(status: status, updated_at: Time.current)
      return redirect_to(admin_organization_path(organization), alert: "The organization changed before this decision was saved. Reload and try again.") unless updated == 1

      organization.reload
      OrganizationModerationLog.create!(
        organization: organization,
        actor: current_user,
        from_status: previous_status,
        to_status: status,
        note: note
      )
      if organization.owner
        NotificationService.notify(
          user: organization.owner,
          type: "organization_#{status}",
          title: "Organization #{status.humanize.downcase}",
          body: "#{organization.name} was #{status.humanize.downcase}.",
          record: organization,
          action_url: "/organization/profile"
        )
      end
      redirect_to admin_organization_path(organization), notice: "Organization marked #{status.humanize.downcase}."
    end
  end
end
