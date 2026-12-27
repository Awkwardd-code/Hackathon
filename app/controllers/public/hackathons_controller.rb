module Public
  class HackathonsController < ApplicationController
    def index
      @events = Hackathon.publicly_visible.order_by(starts_at: :asc).to_a.map { |hackathon| event_data(hackathon) }
      @featured_event = @events.find { |event| event[:featured] && event[:status] == "open" }
      @open_events = @events.select { |event| event[:status] == "open" && event != @featured_event }
      @soon_events = @events.select { |event| event[:status] == "soon" }
      @closed_events = @events.select { |event| event[:status] == "closed" }
      @past_events = @events.select { |event| event[:status] == "past" }
      @topics = @events.flat_map { |event| event[:topic] }.uniq.sort
    end

    def show
      criteria = Hackathon.publicly_visible
      hackathon = if BSON::ObjectId.legal?(params[:id])
        criteria.where(id: params[:id]).first
      else
        criteria.where(slug: params[:id]).first
      end
      @event = event_data(hackathon) if hackathon
      head :not_found unless @event
    end

    private

    def event_data(hackathon)
      organization = hackathon.organization
      {
        id: hackathon.respond_to?(:slug) ? hackathon.slug.presence || hackathon.id.to_s : hackathon.id.to_s,
        title: hackathon.title,
        organizer: organization.name,
        mode: hackathon.mode == "offline" ? "in-person" : hackathon.mode,
        status: public_status(hackathon),
        date: public_date(hackathon),
        topic: hackathon.tags.presence || [],
        image: hackathon.cover_image_url.presence || "home/team-planning.jpg",
        description: hackathon.short_description.presence || hackathon.description,
        featured: hackathon.respond_to?(:featured?) && hackathon.featured?,
        live: true,
        hackathon: hackathon.respond_to?(:persisted?) && hackathon.persisted? ? hackathon : nil
      }
    end

    def public_status(hackathon)
      status = if hackathon.respond_to?(:registration_status)
        hackathon.registration_status
      elsif hackathon.ends_at && hackathon.ends_at < Time.current
        "past"
      elsif hackathon.registration_opens_at && hackathon.registration_opens_at > Time.current
        "soon"
      elsif hackathon.registration_opens_at
        "open"
      else
        "not_tracked"
      end
      case status
      when "open" then "open"
      when "soon" then "soon"
      when "past" then "past"
      else "closed"
      end
    end

    def public_date(hackathon)
      return "Dates to be announced" unless hackathon.starts_at
      return hackathon.starts_at.to_date.to_fs(:long) unless hackathon.ends_at

      "#{hackathon.starts_at.to_date.to_fs(:long)} – #{hackathon.ends_at.to_date.to_fs(:long)}"
    end
  end
end
