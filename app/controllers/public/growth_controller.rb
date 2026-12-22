module Public
  class GrowthController < ApplicationController
    SERIES = {
      title: "How to win a hackathon",
      description: "Short episodes from hackathon winners: the mindset, the plan, the build and the pitch.",
      episode_count: 5,
      free_episode: "Your roadmap to hackathon success"
    }.freeze

    def index
      @series = SERIES
    end
  end
end
