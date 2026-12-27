module Organizations
  class MembersController < ApplicationController
    before_action :set_organization
    before_action :set_membership

    def update
      return head :forbidden unless @organization.owner_id == current_user.id

      role = params.require(:membership).permit(:role)[:role].to_s
      return redirect_to("/organization/team-members", alert: "Choose a permitted member role.") unless %w[manager editor viewer].include?(role)

      @membership.update!(role: role)
      redirect_to "/organization/team-members", notice: "Member role updated."
    end

    def destroy
      return head :forbidden unless @organization.can_manage?(current_user)

      @membership.destroy!
      redirect_to "/organization/team-members", notice: "Organization member removed."
    end

    private

    def set_organization
      @organization = Organization.for_user(current_user).first
      head :not_found unless @organization
    end

    def set_membership
      return if performed? || !@organization
      return head :not_found unless BSON::ObjectId.legal?(params[:id])

      @membership = @organization.memberships.where(id: params[:id]).first
      head :not_found unless @membership
    end
  end
end
