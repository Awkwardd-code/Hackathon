module Public
  class HackathonsController < ApplicationController
    EVENTS = [
      {
        id: "aether-2027",
        title: "Aether '27 — India's Biggest Vibe Coding Hackathon",
        organizer: "HackIndia Originals",
        mode: "online",
        status: "open",
        date: "Jan 4 – 29, 2027",
        topic: [ "Vibe coding", "AI/ML" ],
        image: "home/present-ideas.jpg",
        featured: true,
        description: "A sample community event focused on building ambitious ideas with modern AI tools."
      },
      {
        id: "fin-next-2027",
        title: "HackIndia Originals — FIN/NEXT 2027",
        organizer: "HackIndia Originals",
        mode: "online",
        status: "open",
        date: "Jan 18 – Feb 28, 2027",
        topic: [ "Banking", "Digital payments" ],
        image: "home/team-planning.jpg",
        description: "A sample fintech challenge for teams exploring the next generation of financial products."
      },
      {
        id: "prompt-time-2027",
        title: "PROMPT TIME 2027 — A Voice, Image and Video AI Hackathon",
        organizer: "Virtual",
        mode: "online",
        status: "open",
        date: "Mar 1 – 28, 2027",
        topic: [ "Voice AI", "Video AI", "Image AI" ],
        image: "home/workshop.jpg",
        description: "A sample creative AI event spanning voice, image, and video experiences."
      },
      {
        id: "web3-hack-2027",
        title: "HackIndia Originals — Web3 Hack '27",
        organizer: "HackIndia Originals",
        mode: "online",
        status: "open",
        date: "Mar 29 – Apr 25, 2027",
        topic: [ "Web3", "Blockchain" ],
        image: "home/build-together.jpg",
        description: "A sample Web3 build sprint for useful, accessible blockchain applications."
      },
      {
        id: "eigenfield-2027",
        title: "HackIndia Originals — EigenField 2027",
        organizer: "Echelon Institute of Technology",
        mode: "in-person",
        status: "soon",
        date: "Mar 12 – 13, 2027",
        topic: [ "AI/ML", "Generative AI" ],
        image: "home/hero-team.jpg",
        description: "A sample campus event exploring practical applications of AI."
      },
      {
        id: "aether-shikhar-2027",
        title: "HackIndia Originals — Shikhar 2027",
        organizer: "Chitkara University",
        mode: "in-person",
        status: "soon",
        date: "Mar 17 – 18, 2027",
        topic: [ "Generative AI", "Web3" ],
        image: "home/present-ideas.jpg",
        description: "A sample university hackathon for teams building bold, interdisciplinary ideas."
      },
      {
        id: "ai-agents-2027",
        title: "HackIndia Originals — AI Agents Hackathon '27",
        organizer: "Virtual",
        mode: "online",
        status: "soon",
        date: "May 10 – Jun 2, 2027",
        topic: [ "AI", "AI agents" ],
        image: "home/team-planning.jpg",
        description: "A sample event for designing helpful, responsible AI agent experiences."
      },
      {
        id: "agentverse-2027",
        title: "AgentVerse '27 | Season 2",
        organizer: "Virtual",
        mode: "online",
        status: "soon",
        date: "Oct 4 – 17, 2027",
        topic: [ "AI", "AI/ML", "Agents" ],
        image: "home/workshop.jpg",
        description: "A sample online event for teams experimenting with agent-powered tools."
      },
      {
        id: "lawyers-ai-2027",
        title: "AI for Lawyers Hackathon | Season 2",
        organizer: "Virtual",
        mode: "online",
        status: "soon",
        date: "Jun 14 – Jul 18, 2027",
        topic: [ "AI/ML", "Legal tech" ],
        image: "home/build-together.jpg",
        description: "A sample legal-tech challenge focused on thoughtful, practical AI tools."
      },
      {
        id: "agentverse-2026",
        title: "AgentVerse '26 — AI Agents Hackathon",
        organizer: "OpenAI",
        mode: "online",
        status: "past",
        date: "Oct 30 – Dec 5, 2026",
        topic: [ "AI", "AI agents", "Automation" ],
        image: "home/hero-team.jpg",
        description: "A sample past-event card showing how completed community hackathons appear."
      },
      {
        id: "ai-lawyers-2026",
        title: "AI for Lawyers Hackathon",
        organizer: "Virtual",
        mode: "online",
        status: "past",
        date: "Nov 2 – Dec 1, 2026",
        topic: [ "AI/ML", "Generative AI", "Web3" ],
        image: "home/present-ideas.jpg",
        description: "A sample archive entry for a completed legal technology hackathon."
      },
      {
        id: "protocol-ai-2026",
        title: "13th Protocol: An AI Hackathon '26",
        organizer: "KCCM, Greater Noida",
        mode: "in-person",
        status: "past",
        date: "Nov 28 – 29, 2026",
        topic: [ "AI", "Web3" ],
        image: "home/team-planning.jpg",
        description: "A sample archive entry for an in-person AI hackathon."
      },
      {
        id: "ai-first-2026",
        title: "AI-First Startup Hackathon",
        organizer: "Virtual",
        mode: "online",
        status: "past",
        date: "Sep 2 – Nov 1, 2026",
        topic: [ "AI", "ML", "AI agents" ],
        image: "home/workshop.jpg",
        description: "A sample archive entry for a startup-focused AI build challenge."
      },
      {
        id: "cybertech-2026",
        title: "HackIndia AI & CyberTech Hackathon 2026",
        organizer: "Kanpur Institute of Technology",
        mode: "in-person",
        status: "past",
        date: "Oct 25 – 26, 2026",
        topic: [ "AI/ML", "Web3", "Cybersecurity" ],
        image: "home/build-together.jpg",
        description: "A sample archive entry for a campus AI and cybersecurity event."
      },
      {
        id: "hack-genesis-2026",
        title: "HACK GENESIS 2026",
        organizer: "CHRIST University",
        mode: "in-person",
        status: "past",
        date: "Oct 21 – 23, 2026",
        topic: [ "AI/ML", "Web3", "Blockchain" ],
        image: "home/hero-team.jpg",
        description: "A sample archive entry for a student-led build event."
      },
      {
        id: "hacktoberfest-2026",
        title: "HACKTOBERFEST HACK DAY HAMIRPUR '26",
        organizer: "National Institute of Technology Hamirpur",
        mode: "in-person",
        status: "past",
        date: "Oct 10 – 11, 2026",
        topic: [ "AI/ML", "Web3", "Generative AI" ],
        image: "home/team-planning.jpg",
        description: "A sample archive entry for a collaborative campus hack day."
      },
      {
        id: "pixels-products-2026",
        title: "Pixels to Products — Cloudinary AI Hackathon 2026",
        organizer: "Virtual",
        mode: "online",
        status: "past",
        date: "Sep 15 – Oct 4, 2026",
        topic: [ "AI", "Cloudinary" ],
        image: "home/present-ideas.jpg",
        description: "A sample archive entry for a creative cloud and AI challenge."
      },
      {
        id: "hackindia-spark-2026",
        title: "HackIndia Spark-10 — Uttarakhand",
        organizer: "Graphic Era University",
        mode: "in-person",
        status: "past",
        date: "Sep 27 – 28, 2026",
        topic: [ "Full stack", "Web", "AI" ],
        image: "home/workshop.jpg",
        description: "A sample archive entry for a regional campus hackathon."
      },
      {
        id: "adaptation-2026",
        title: "Adaptation AutoScient Challenge Part 2",
        organizer: "Virtual",
        mode: "online",
        status: "past",
        date: "Aug 10 – 30, 2026",
        topic: [ "AI", "Science" ],
        image: "home/build-together.jpg",
        description: "A sample archive entry for an applied science and AI challenge."
      }
    ].freeze

    def index
      @events = EVENTS
      @featured_event = EVENTS.find { |event| event[:featured] }
      @open_events = EVENTS.select { |event| event[:status] == "open" && !event[:featured] }
      @soon_events = EVENTS.select { |event| event[:status] == "soon" }
      @past_events = EVENTS.select { |event| event[:status] == "past" }
      @topics = EVENTS.flat_map { |event| event[:topic] }.uniq.sort
    end

    def show
      @event = EVENTS.find { |event| event[:id] == params[:id] }
      head :not_found unless @event
    end
  end
end
