module Organizations
  class HackathonsController < ApplicationController
    before_action :set_organization
    before_action :set_hackathon, only: %i[update destroy preview submit publish cancel]
    before_action :rate_limit_creation, only: :create

    def create
      return render_error(:forbidden, "Your organization cannot create hackathons.") unless @organization.can_edit_events?(current_user)

      draft_token = params.dig(:hackathon, :draft_token).to_s
      @hackathon = if draft_token.match?(/\A[0-9a-f-]{36}\z/i)
        @organization.hackathons.where(client_draft_token: draft_token, status: "draft").first
      end
      @hackathon ||= @organization.hackathons.new(client_draft_token: draft_token.presence)
      assign_hackathon_attributes
      @hackathon.status = "draft"
      save_hackathon(:created)
    end

    def update
      return render_error(:forbidden, "This event can no longer be edited.") unless @organization.can_edit_events?(current_user)
      return render_error(:conflict, "Only drafts and events with requested changes can be edited.") unless %w[draft changes_requested].include?(@hackathon.status)

      assign_hackathon_attributes
      save_hackathon(:ok)
    end

    def destroy
      return render_error(:forbidden, "Your organization cannot delete hackathons.") unless @organization.can_manage?(current_user)
      return render_error(:conflict, "Only an unpublished draft can be deleted.") unless %w[draft rejected changes_requested].include?(@hackathon.status)

      @hackathon.destroy!
      head :no_content
    end

    def preview
      @event = public_event_data(@hackathon)
      render "public/hackathons/show", layout: "application"
    end

    def submit
      return render_error(:forbidden, "Your organization cannot submit hackathons.") unless @organization.can_edit_events?(current_user)
      return render_error(:unprocessable_content, @hackathon.errors.full_messages.join(", ")) unless @hackathon.transition_to!("pending_approval", actor: current_user)

      render json: { status: @hackathon.status, message: "Hackathon submitted for approval." }
    end

    def publish
      return render_error(:forbidden, "Your organization cannot publish hackathons.") unless @organization.can_manage?(current_user)
      return render_error(:unprocessable_content, "The organization must be approved before publishing.") unless @organization.status == "approved"
      return render_error(:unprocessable_content, @hackathon.errors.full_messages.join(", ")) unless @hackathon.transition_to!("published", actor: current_user)

      render json: { status: @hackathon.status, public_url: hackathon_path(@hackathon.slug) }
    end

    def cancel
      return render_error(:forbidden, "Your organization cannot cancel hackathons.") unless @organization.can_manage?(current_user)

      note = params.permit(:note)[:note].to_s.strip
      return render_error(:unprocessable_content, @hackathon.errors.full_messages.join(", ")) unless @hackathon.transition_to!("cancelled", actor: current_user, note: note)

      redirect_to "/organization/hackathons/#{@hackathon.id}", notice: "Hackathon cancelled."
    end

    private

    def set_organization
      @organization = Organization.for_user(current_user).first
      if @organization.nil? && action_name == "create"
        name = current_user.full_name.presence || current_user.email.to_s.split("@").first.humanize
        @organization = Organization.create!(owner: current_user, name: name, status: "pending")
      end
      render_error(:not_found, "Create or join an organization profile before managing hackathons.") unless @organization
    end

    def rate_limit_creation
      allowed = Authentication::RateLimiter.allow?(
        key: "organization_hackathon_create:#{@organization.id}:#{current_user.id}",
        limit: 20,
        window: 1.hour
      )
      render_error(:too_many_requests, "Too many hackathon drafts have been created. Try again later.") unless allowed
    end

    def set_hackathon
      return if performed?
      return render_error(:not_found, "Hackathon not found.") unless BSON::ObjectId.legal?(params[:id])

      @hackathon = @organization.hackathons.where(id: params[:id]).first
      render_error(:not_found, "Hackathon not found.") unless @hackathon
    end

    def assign_hackathon_attributes
      attributes = params.require(:hackathon).permit(
        :title, :short_description, :description, :category, :website, :format, :theme, :language,
        :country, :city, :timezone, :venue, :event_url, :starts_at, :ends_at, :registration_opens,
        :registration_closes, :participation, :minimum_team_size, :maximum_team_size, :participant_limit,
        :team_limit, :eligibility, :requirements, :registration_questions, :required_documents,
        :tracks, :problems, :submission_requirements, :submission_deadline, :file_types,
        :judging_starts, :judging_deadline, :results_at, :judge_instructions, :criteria,
        :judge_count, :results_visibility, :feedback_visibility, :first_prize, :second_prize,
        :third_prize, :other_awards, :benefits, :terms, :currency, :sponsors, :mentors_speakers,
        :faqs, :repository_required, :demo_required, :first_prize_amount, :second_prize_amount,
        :third_prize_amount, :cover_media_id, :logo_media_id, :thumbnail_media_id, :tags, :draft_token
      )
      data = attributes.to_h
      timezone = data["timezone"].presence || Time.zone.name

      @hackathon.assign_attributes(
        title: data["title"],
        short_description: data["short_description"],
        description: data["description"],
        category: data["category"],
        website_url: data["website"],
        mode: data["format"],
        theme: data["theme"],
        language: data["language"],
        country: data["country"],
        city: data["city"],
        timezone: data["timezone"],
        venue: data["venue"],
        event_url: data["event_url"],
        starts_at: parse_local_time(data["starts_at"], timezone),
        ends_at: parse_local_time(data["ends_at"], timezone),
        registration_opens_at: parse_local_time(data["registration_opens"], timezone),
        registration_closes_at: parse_local_time(data["registration_closes"], timezone),
        submission_deadline: parse_local_time(data["submission_deadline"], timezone),
        judging_starts_at: parse_local_time(data["judging_starts"], timezone),
        judging_deadline: parse_local_time(data["judging_deadline"], timezone),
        results_at: parse_local_time(data["results_at"], timezone),
        tags: normalize_tags(data["tags"]),
        participation_settings: {
          "mode" => normalize_participation(data["participation"]),
          "minimum_team_size" => data["minimum_team_size"].presence || 1,
          "maximum_team_size" => data["maximum_team_size"].presence || 4,
          "participant_limit" => data["participant_limit"],
          "team_limit" => data["team_limit"],
          "eligibility" => data["eligibility"],
          "requirements" => data["requirements"],
          "registration_questions" => lines(data["registration_questions"])
        }.compact,
        submission_settings: {
          "tracks" => lines(data["tracks"]),
          "problems" => data["problems"],
          "requirements" => data["submission_requirements"],
          "required_documents" => lines(data["required_documents"]),
          "file_types" => lines(data["file_types"]),
          "repository_required" => data["repository_required"] == "1",
          "demo_required" => data["demo_required"] == "1"
        },
        judging_settings: {
          "starts_at" => data["judging_starts"],
          "deadline" => data["judging_deadline"],
          "criteria" => parse_criteria(data["criteria"]),
          "instructions" => data["judge_instructions"],
          "judge_count" => data["judge_count"],
          "results_visibility" => data["results_visibility"],
          "feedback_visibility" => data["feedback_visibility"] == "1"
        },
        awards: build_awards(data),
        sponsors: lines(data["sponsors"]).map { |name| { "name" => name } },
        faqs: parse_faqs(data["faqs"]),
        additional_information: {
          "benefits" => data["benefits"],
          "terms" => data["terms"],
          "currency" => data["currency"],
          "mentors_speakers" => data["mentors_speakers"]
        }.compact
      )
      @hackathon.client_draft_token ||= data["draft_token"] if @hackathon.new_record?
      assign_cover_media(data["cover_media_id"])
      assign_hackathon_media(data["logo_media_id"], "hackathon_logo", :logo_media_id, :logo_image_url)
      assign_hackathon_media(data["thumbnail_media_id"], "hackathon_thumbnail", :thumbnail_media_id, :thumbnail_image_url)
    end

    def assign_cover_media(media_id)
      assign_hackathon_media(media_id, "hackathon_cover", :cover_media_id, :cover_image_url)
    end

    def assign_hackathon_media(media_id, purpose, id_field, url_field)
      return if media_id.blank?
      return render_error(:unprocessable_content, "The selected image is invalid.") unless BSON::ObjectId.legal?(media_id)

      asset = MediaAsset.where(id: media_id, user_id: current_user.id, purpose: purpose).first
      return render_error(:forbidden, "You cannot use this image.") unless asset

      @hackathon.public_send("#{id_field}=", asset.id)
      @hackathon.public_send("#{url_field}=", asset.secure_url)
    end

    def save_hackathon(status)
      return if performed?

      @hackathon.save!
      render json: {
        id: @hackathon.id.to_s,
        status: @hackathon.status,
        slug: @hackathon.slug,
        edit_url: edit_organization_hackathon_path(@hackathon.id),
        preview_url: preview_organization_hackathon_path(@hackathon.id),
        message: "Draft saved."
      }, status: status
    rescue Mongoid::Errors::Validations => error
      render json: { errors: error.document.errors.full_messages }, status: :unprocessable_content
    end

    def normalize_tags(value)
      Array(value).flat_map { |tag| tag.to_s.split(",") }.map(&:strip).reject(&:blank?).uniq.first(20)
    end

    def normalize_participation(value)
      {
        "Teams" => "teams",
        "Individuals" => "individuals",
        "Teams or individuals" => "teams_or_individuals"
      }.fetch(value, value.to_s)
    end

    def lines(value)
      value.to_s.split(/[,\n]/).map(&:strip).reject(&:blank?)
    end

    def parse_local_time(value, timezone)
      return if value.blank?

      zone = ActiveSupport::TimeZone[timezone]
      return if zone.nil?

      zone.parse(value)
    end

    def parse_criteria(value)
      lines(value).map do |line|
        name, weight = line.split(":", 2).map(&:strip)
        { "name" => name, "weight" => weight.presence }.compact
      end
    end

    def build_awards(data)
      %w[first_prize second_prize third_prize other_awards].filter_map do |key|
        title = data[key].to_s.strip
        next if title.blank?

        amount_key = "#{key}_amount"
        { "title" => title, "place" => key.delete_suffix("_prize").humanize, "amount" => data[amount_key], "currency" => data["currency"] }.compact
      end
    end

    def parse_faqs(value)
      lines(value).filter_map do |line|
        question, answer = line.split("|", 2).map(&:strip)
        { "question" => question, "answer" => answer } if question.present? && answer.present?
      end
    end

    def public_event_data(hackathon)
      {
        id: hackathon.slug,
        title: hackathon.title,
        organizer: @organization.name,
        mode: { "offline" => "in-person" }.fetch(hackathon.mode, hackathon.mode),
        status: "closed",
        date: [ hackathon.starts_at, hackathon.ends_at ].compact.map { |time| time.to_date.to_fs(:long) }.join(" – ").presence || "Dates to be announced",
        topic: hackathon.tags || [],
        image: hackathon.cover_image_url.presence || "home/team-planning.jpg",
        description: hackathon.short_description.presence || hackathon.description,
        live: false,
        hackathon: hackathon,
        preview: true
      }
    end

    def render_error(status, message)
      render json: { error: message }, status: status
    end
  end
end
