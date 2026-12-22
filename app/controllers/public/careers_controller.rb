module Public
  class CareersController < ApplicationController
    DEMO_JOB = {
      id: "demo-community-marketing-intern",
      title: "Community Marketing Intern",
      company: "NEXORA demo listing",
      type: "Internship",
      work_type: "Remote",
      duration: "3 months",
      stipend: "₹10,000",
      period: "month",
      deadline: "Rolling",
      openings: "1",
      skills: [ "Social media", "Content writing", "Community" ],
      description: "Help shape how builders discover NEXORA. This example role demonstrates the careers experience; replace it with a verified opportunity before publishing."
    }.freeze

    def index
      @job = DEMO_JOB
    end

    def applications; end

    def new; end

    def show
      return head(:not_found) unless params[:id] == DEMO_JOB[:id]

      @job = DEMO_JOB
    end
  end
end
