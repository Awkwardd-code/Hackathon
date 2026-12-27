module Admin
  class HackathonsController < BaseController
    def index
      @page_title = "Hackathon Management"
      @page_description = "Review hackathon records, event dates, and organization associations."
      @active_page = "hackathons"
      @query = params[:q].to_s.strip[0, 100]
      @status_options = Hackathon.distinct(:status).compact.sort
      @status_options += %w[ongoing completed] unless (@status_options & %w[ongoing completed]).any?
      @status_filter = (@status_options + %w[ongoing completed]).uniq.include?(params[:status]) ? params[:status] : nil
      @mode_options = Hackathon.distinct(:mode).compact.sort
      criteria = Hackathon.all
      criteria = if @status_filter == "ongoing"
        criteria.where(:starts_at.lte => Time.current, :ends_at.gte => Time.current)
      elsif @status_filter == "completed"
        criteria.where(:ends_at.lt => Time.current)
      elsif @status_options.include?(@status_filter)
        criteria.where(status: @status_filter)
      else
        criteria
      end
      @mode_filter = @mode_options.include?(params[:mode]) ? params[:mode] : nil
      criteria = criteria.where(mode: @mode_filter) if @mode_filter
      if @query.present?
        expression = Regexp.new(Regexp.escape(@query), Regexp::IGNORECASE)
        criteria = criteria.any_of({ title: expression }, { description: expression })
      end
      @hackathons = criteria.order_by(created_at: :desc).limit(100).to_a
      @hackathon_count = Hackathon.count
      @active_count = Hackathon.where(:starts_at.lte => Time.current, :ends_at.gte => Time.current).count
      @submission_counts = Submission.where(:hackathon_id.in => @hackathons.map(&:id)).to_a.group_by(&:hackathon_id)
    end

    def pending
      @page_title = "Hackathon Approval Queue"
      @page_description = "Review submitted event configurations and record a moderation decision."
      @active_page = "pending_hackathons"
      @query = ""
      @status_options = Hackathon.distinct(:status).compact.sort
      @status_filter = "pending_approval"
      @mode_options = Hackathon.distinct(:mode).compact.sort
      @mode_filter = nil
      @hackathons = Hackathon.where(status: "pending_approval").order_by(created_at: :asc).limit(100).to_a
      @hackathon_count = Hackathon.where(status: "pending_approval").count
      @active_count = Hackathon.where(:starts_at.lte => Time.current, :ends_at.gte => Time.current).count
      @submission_counts = Submission.where(:hackathon_id.in => @hackathons.map(&:id)).to_a.group_by(&:hackathon_id)
      render :index
    end

    def show
      @hackathon = Hackathon.find(params[:id])
      @page_title = @hackathon.title
      @page_description = "Review event details, status history, and moderation actions."
      @active_page = "hackathons"
      @organization = @hackathon.organization
      @teams = Team.where(hackathon_id: @hackathon.id).order_by(created_at: :desc).limit(50).to_a
      @submissions = Submission.where(hackathon_id: @hackathon.id).order_by(created_at: :desc).limit(50).to_a
      @judges = Judge.where(hackathon_id: @hackathon.id).order_by(created_at: :desc).limit(50).to_a
      @announcements = Announcement.where(hackathon_id: @hackathon.id).order_by(created_at: :desc).limit(20).to_a
      @moderation_logs = HackathonModerationLog.where(hackathon_id: @hackathon.id).order_by(created_at: :desc).limit(50).to_a
    end

    def approve
      moderate("approved")
    end

    def request_changes
      moderate("changes_requested", required_note: true)
    end

    def reject
      moderate("rejected", required_note: true)
    end

    private

    def moderate(target, required_note: false)
      hackathon = Hackathon.find(params[:id])
      note = params.permit(:note)[:note].to_s.strip
      return redirect_to(admin_hackathon_path(hackathon), alert: "A review note is required.") if required_note && note.blank?
      unless hackathon.transition_to!(target, actor: current_user, note: note)
        return redirect_to(admin_hackathon_path(hackathon), alert: hackathon.errors.full_messages.to_sentence)
      end

      redirect_to admin_hackathon_path(hackathon), notice: "Hackathon marked #{target.humanize.downcase}."
    end
  end
end
