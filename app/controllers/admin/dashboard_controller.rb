module Admin
  class DashboardController < BaseController
    PERIOD_DAYS = {
      "7d" => 7,
      "30d" => 30,
      "90d" => 90,
      "6m" => 183,
      "1y" => 365
    }.freeze

    def show
      @page_title = "Platform Overview"
      @page_description = "Monitor the NEXORA ecosystem using records currently available in the application."
      @active_page = "dashboard"
      @period = PERIOD_DAYS.key?(params[:period]) ? params[:period] : "7d"
      @total_users = User.count
      @active_users = User.where(:last_login_at.gte => 30.days.ago).count
      @organization_count = Organization.count
      @judge_count = User.where(role: "judge").count
      @active_hackathons = Hackathon.where(:starts_at.lte => Time.current, :ends_at.gte => Time.current).count
      @hackathon_count = Hackathon.count
      @published_hackathons = Hackathon.where(status: "published").count
      @completed_hackathons = Hackathon.where(:ends_at.lt => Time.current).count
      @archived_hackathons = Hackathon.where(:status.in => %w[suspended archived]).count
      @submission_count = Submission.count
      @team_count = Team.count
      @registration_count = Registration.count
      @role_counts = User::ROLES.index_with { |role| User.where(role: role).count }
      @growth_buckets = growth_buckets(PERIOD_DAYS.fetch(@period))
      @recent_audit_logs = AuthenticationAuditLog.order_by(created_at: :desc).limit(8).to_a
      @pending_accounts = User.where(account_status: "pending_approval").count
      @unverified_accounts = User.where(account_status: "pending_verification").count
      @pending_organizations = Organization.where(status: "pending").count
      @platform_health = platform_health
      @recent_users_by_id = User.where(:id.in => @recent_audit_logs.flat_map { |log| [ log.actor_user_id, log.target_user_id ] }.compact.uniq)
        .to_a.index_by { |user| user.id.to_s }
    end

    private

    def growth_buckets(days)
      period_start = Time.zone.today - (days - 1)
      intervals = if days <= 30
        (0...days).map { |offset| date = period_start + offset; [ date, date + 1, date.strftime("%b %-d") ] }
      elsif days <= 90
        (0...13).map do |offset|
          date = period_start + (offset * 7)
          [ date, [ date + 7, Time.zone.today + 1 ].min, date.strftime("%b %-d") ]
        end
      else
        month_count = days == 183 ? 6 : 12
        first_month = Time.zone.today.beginning_of_month - (month_count - 1).months
        (0...month_count).map do |offset|
          date = first_month + offset.months
          [ date, (date + 1.month).beginning_of_month, date.strftime("%b") ]
        end
      end

      intervals.filter_map do |start_date, end_date, label|
        next if start_date > Time.zone.today

        count = User.where(:created_at.gte => start_date.beginning_of_day)
          .where(:created_at.lt => end_date.beginning_of_day)
          .count
        { label: label, count: count }
      end
    end

    def platform_health
      [
        { name: "Application", status: "Responding to this request", state: "is-positive" },
        { name: "MongoDB", status: "Dashboard queries completed", state: "is-positive" },
        { name: "Authentication", status: "Routes configured; not continuously monitored", state: "is-neutral" },
        {
          name: "Email delivery",
          status: Authentication::Configuration.smtp_configured? ? "SMTP configured; delivery not tested" : "Not configured",
          state: "is-neutral"
        },
        { name: "Cloudinary", status: ENV["CLOUDINARY_URL"].present? ? "Configured; uploads not health-checked" : "Not configured", state: "is-neutral" },
        { name: "External monitoring", status: "Not connected", state: "is-neutral" }
      ]
    end
  end
end
