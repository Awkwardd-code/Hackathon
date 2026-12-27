module Public
  class OrganizationsController < ApplicationController
    def index
      @organizations = Organization.publicly_visible.order_by(name: :asc).to_a
    end

    def show
      @organization = if BSON::ObjectId.legal?(params[:id])
        Organization.publicly_visible.where(id: params[:id]).first
      end
      @hackathons = Hackathon.publicly_visible.where(organization_id: @organization.id).order_by(starts_at: :asc).to_a if @organization
      head :not_found unless @organization
    end
  end
end
