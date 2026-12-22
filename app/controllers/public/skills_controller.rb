module Public
  class SkillsController < ApplicationController
    SKILL_CATEGORIES = [
      {
        key: "front-end",
        name: "Front-end",
        skills: [
          [ "HTML & CSS", "Build accessible pages with semantic markup and responsive layouts.", "H" ],
          [ "JavaScript", "Add useful interactions and understand the language behind modern web apps.", "JS" ],
          [ "TypeScript", "Make JavaScript projects easier to understand with practical types.", "TS" ],
          [ "React", "Build reusable interfaces with components, props, state, and hooks.", "R" ],
          [ "Next.js", "Create fast web apps with routing, rendering, and server components.", "N" ],
          [ "Tailwind CSS", "Style responsive interfaces with a consistent utility-first workflow.", "TW" ]
        ]
      },
      {
        key: "back-end",
        name: "Back-end",
        skills: [
          [ "REST APIs", "Design clear APIs with routes, methods, validation, and response codes.", "API" ],
          [ "SQL", "Model data and write useful queries with joins, filters, and aggregates.", "SQL" ],
          [ "Authentication", "Protect accounts with secure sign-in and access-control patterns.", "AU" ],
          [ "Node.js", "Build server-side JavaScript services and understand the event loop.", "N" ],
          [ "Express", "Create maintainable Node APIs with middleware and clear route structure.", "EX" ],
          [ "PostgreSQL", "Work with relational data, constraints, indexes, and transactions.", "PG" ],
          [ "MongoDB", "Model document data and query collections for application features.", "DB" ],
          [ "Docker", "Package an application and its dependencies in repeatable containers.", "DK" ],
          [ "Deployment", "Ship a web project with environment variables, logs, and a release flow.", "DP" ],
          [ "Data Structures", "Choose practical structures for organizing and processing information.", "DS" ],
          [ "Algorithms", "Solve common problems by comparing clear, efficient approaches.", "AL" ],
          [ "Object-oriented design", "Organize application behavior with focused objects and clear boundaries.", "OO" ],
          [ "Testing", "Write unit and API tests that catch regressions and protect behavior.", "QA" ]
        ]
      },
      {
        key: "full-stack",
        name: "Full stack",
        skills: [
          [ "Git & GitHub", "Track changes, collaborate through branches, and review pull requests.", "GH" ],
          [ "Portfolio", "Present your projects with clear context, decisions, and outcomes.", "PF" ],
          [ "Full-stack app", "Connect a user interface, API, and database into one working product.", "FS" ],
          [ "System design", "Map the main parts of a service and how they communicate.", "SD" ],
          [ "Design patterns", "Recognize reusable approaches without overcomplicating your code.", "DP" ],
          [ "Developer tools", "Use your editor, terminal, and debugging tools more effectively.", "DT" ]
        ]
      },
      {
        key: "ai",
        name: "AI",
        skills: [
          [ "Prompt engineering", "Write clear instructions and evaluate model responses.", "AI" ],
          [ "AI-assisted coding", "Use coding assistants thoughtfully while validating generated changes.", "AI" ],
          [ "Claude Code", "Explore an agentic coding workflow with safe review habits.", "CC" ],
          [ "LLM APIs", "Connect a language model to an application through an API.", "LLM" ],
          [ "AI agents", "Build a bounded tool-using workflow with explicit checks.", "AG" ],
          [ "Retrieval-augmented generation", "Ground model responses in a searchable knowledge source.", "RAG" ],
          [ "Model evaluation", "Check AI outputs for quality, consistency, and failure cases.", "EV" ],
          [ "AI prototyping", "Turn a product idea into a small, testable AI-assisted experience.", "PX" ]
        ]
      },
      {
        key: "data",
        name: "Data",
        skills: [
          [ "Python for data", "Explore and transform datasets with practical Python tools.", "PY" ],
          [ "SQL analytics", "Answer questions with grouped, filtered, and joined data.", "SQ" ],
          [ "Data visualization", "Choose charts that communicate patterns clearly.", "DV" ],
          [ "Data pipelines", "Move and validate data through a repeatable workflow.", "PL" ]
        ]
      },
      {
        key: "web3",
        name: "Web3",
        skills: [
          [ "Solidity", "Write and test the core logic of an Ethereum smart contract.", "S" ],
          [ "Ethereum", "Understand wallets, transactions, and contract interactions.", "E" ]
        ]
      },
      {
        key: "mobile",
        name: "Mobile",
        skills: [
          [ "React Native", "Build a cross-platform mobile interface with familiar React patterns.", "RN" ]
        ]
      },
      {
        key: "design",
        name: "Design",
        skills: [
          [ "UI/UX", "Plan clear user flows and turn them into accessible interface designs.", "UX" ]
        ]
      },
      {
        key: "getting-hired",
        name: "Getting hired",
        skills: [
          [ "LinkedIn profile", "Make your profile and project highlights easier to understand.", "in" ],
          [ "Technical interviews", "Practice explaining your thinking through common interview problems.", "TI" ]
        ]
      }
    ].freeze

    PORTFOLIO_LESSONS = [
      {
        number: 1,
        title: "Pick a project worth showing",
        duration: 4,
        intro: "Choose one project that is easiest to understand and review.",
        focus: [
          "Check that it has one user, one problem, and one visible result.",
          "Write a 30-second explanation before you polish the repo."
        ],
        key_point: "One clear project",
        key_detail: "Your portfolio starts with one project, not five half-finished repos. Pick a project a reviewer can understand fast: it should solve one clear problem for one clear user, with a result they can see.",
        examples: [
          "College event tracker",
          "UPI expense splitter",
          "Hostel complaint form",
          "Campus bus tracker",
          "Placement prep dashboard",
          "Mess menu page"
        ],
        checklist: [
          "Ask if someone you know would actually use it.",
          "Check if it has one user, one problem, and one visible result.",
          "Write a 30-second explanation before you polish the repo."
        ],
        mistake: "Do not chase fancy",
        mistake_detail: "Do not pick a project only because you spent the most time on it. Time spent is not portfolio value. A simple HTML/CSS/JavaScript or React app can work well if the story is clear and the main flow works.",
        template: "Project name:\nProblem it solves:\nWho it is for:\nMain result:\n30-second explanation:",
        questions: [
          {
            prompt: "You have a complete campus bus tracker and a half-built AI student platform. Which is the better first track?",
            options: [ "The bus tracker", "The AI platform", "Both together", "Start a new project" ],
            correct: 0,
            explanation: "A complete, focused project is easier to understand and review."
          },
          {
            prompt: "What makes a project worth showing first?",
            options: [ "Many features", "A fancy tech stack", "One clear problem and result", "The most hours spent" ],
            correct: 2,
            explanation: "A clear problem and visible result make the project easy to explain."
          }
        ]
      },
      {
        number: 2,
        title: "Make your GitHub profile readable",
        duration: 4,
        intro: "Help someone understand who you are and find your best work quickly.",
        focus: [
          "Use a clear profile name and a short, current bio.",
          "Pin the project you chose so it is easy to find."
        ],
        key_point: "Make the first glance count",
        key_detail: "Your profile should make your focus and strongest project obvious. Keep it current, remove empty decoration, and make sure every pinned link works.",
        examples: [ "A one-line builder bio", "Three pinned projects", "A link to a working demo" ],
        checklist: [ "Add a short bio that says what you build.", "Pin your strongest project.", "Open every profile link and check it works." ],
        mistake: "Do not list everything",
        mistake_detail: "A long list of tools does not show what you can do. Put the project and its result first.",
        template: "I build [kind of project] for [people or problem].\nCurrently exploring [one area].\nBest project: [link].",
        questions: [
          { prompt: "What should a reviewer find quickly?", options: [ "Every tool you have tried", "Your strongest project and what it does", "A long personal history", "An empty profile" ], correct: 1, explanation: "Lead with a strong project and a clear explanation." },
          { prompt: "What should you do with pinned links?", options: [ "Leave them unchecked", "Check that they open and still work", "Add as many as possible", "Use private repositories" ], correct: 1, explanation: "Working links help reviewers see your work without friction." }
        ]
      },
      {
        number: 3,
        title: "Turn code into a strong repo",
        duration: 5,
        intro: "Make the project straightforward to run, inspect, and review.",
        focus: [ "Remove secrets and unrelated files before sharing.", "Give the repository a clear name and a useful description." ],
        key_point: "A clean handoff",
        key_detail: "A reviewer should be able to find the entry point, understand the project structure, and try the main flow without guessing.",
        examples: [ "A descriptive repository name", "A short project description", "A working setup command" ],
        checklist: [ "Remove keys, passwords, and private data.", "Delete generated files that do not belong.", "Test the setup instructions from a fresh checkout." ],
        mistake: "Do not commit secrets",
        mistake_detail: "Never include API keys, passwords, or private data in a public repository.",
        template: "Project:\nRun locally:\nMain entry point:\nDemo link:",
        questions: [
          { prompt: "What should never be in a public repository?", options: [ "A README", "A project screenshot", "API keys or passwords", "A license file" ], correct: 2, explanation: "Keep credentials and private data out of source control." },
          { prompt: "How do you check setup instructions?", options: [ "Read them once", "Test them from a fresh checkout", "Assume they work", "Skip the setup section" ], correct: 1, explanation: "A clean checkout reveals missing steps and assumptions." }
        ]
      },
      {
        number: 4,
        title: "Write the README people need",
        duration: 5,
        intro: "Explain the problem, show the result, and help the next person get started.",
        focus: [ "Put the purpose and a useful screenshot near the top.", "Include clear setup steps and known limitations." ],
        key_point: "Show, then explain",
        key_detail: "A focused README answers what the project does, who it helps, how to try it, and where the important parts live.",
        examples: [ "A short overview", "One or two screenshots", "Setup and usage instructions" ],
        checklist: [ "Explain the user and problem in a few lines.", "Add a screenshot or demo link.", "Write setup steps and check them." ],
        mistake: "Do not bury the result",
        mistake_detail: "A reviewer should not need to read the whole codebase to understand the project.",
        template: "## What it does\n## Who it helps\n## Try the demo\n## Run locally\n## What I learned",
        questions: [
          { prompt: "What belongs near the top of a project README?", options: [ "A long changelog", "What the project does and a useful demo", "Every code file", "Unrelated badges" ], correct: 1, explanation: "Make the purpose and result easy to discover." },
          { prompt: "What makes setup instructions useful?", options: [ "They are tested and complete", "They assume hidden dependencies", "They skip environment setup", "They only work on your machine" ], correct: 0, explanation: "Tested instructions help other people run the project." }
        ]
      },
      {
        number: 5,
        title: "Deploy it free and test the link",
        duration: 4,
        intro: "Make your project easy to try without asking someone to install it first.",
        focus: [ "Choose a hosting option that fits the project.", "Test the deployed experience on another device." ],
        key_point: "A link is part of the demo",
        key_detail: "A deployment only helps when the main flow works. Check the public URL, browser console, and key interactions before you share it.",
        examples: [ "A static site host", "A public API demo", "A short screen recording when live hosting is not practical" ],
        checklist: [ "Deploy the main flow.", "Open the public link in a private browser window.", "Check the layout and links on a phone." ],
        mistake: "Do not share an untested link",
        mistake_detail: "A broken link creates friction. Revisit the URL after the final deploy and check the complete journey.",
        template: "Demo URL:\nWhat to click first:\nKnown limitations:",
        questions: [
          { prompt: "What should you do before sharing a deployment?", options: [ "Assume the build succeeded", "Test the public link and main flow", "Only test on your own machine", "Remove the link from the README" ], correct: 1, explanation: "Test the public version the same way a reviewer will use it." },
          { prompt: "What if a live demo is not practical?", options: [ "Share a broken URL", "Hide the project", "Provide a clear recording or alternative demo", "Skip explaining it" ], correct: 2, explanation: "Give reviewers a reliable way to see the result." }
        ]
      },
      {
        number: 6,
        title: "Share it for replies and submit the repo",
        duration: 4,
        intro: "Make a concise project post and ask for feedback you can act on.",
        focus: [ "Share the problem, your result, and a working link.", "Ask one specific question instead of just asking for thoughts." ],
        key_point: "Invite useful feedback",
        key_detail: "A specific question helps people give feedback you can use. Be clear about what you built and what you want to improve next.",
        examples: [ "Does the first screen explain the tool?", "Can you complete the main task on mobile?", "What should I clarify in the README?" ],
        checklist: [ "Add your repository and demo links.", "Explain the user problem and result.", "Ask one focused feedback question." ],
        mistake: "Do not overclaim",
        mistake_detail: "Describe what works today and what is still a prototype. Honest scope makes your work easier to trust.",
        template: "I built [project] for [user/problem].\nTry it: [demo]\nCode: [repo]\nI would love feedback on [specific question].",
        questions: [
          { prompt: "What makes a feedback request easier to answer?", options: [ "A specific question", "A vague request", "No context", "A list of unrelated features" ], correct: 0, explanation: "A focused question gives people something concrete to review." },
          { prompt: "How should you describe unfinished parts?", options: [ "Call them complete", "Hide them", "Clearly state what is and is not ready", "Blame the reviewer" ], correct: 2, explanation: "Clear limits set expectations and build trust." }
        ]
      }
    ].freeze

    def index
      @categories = SKILL_CATEGORIES.map do |category|
        category.merge(count: category[:skills].size)
      end

      @skills = all_skills
    end

    def show
      @skill = all_skills.find { |skill| skill[:slug] == params[:slug] }
      return head :not_found unless @skill

      @lessons = @skill[:slug] == "portfolio" ? PORTFOLIO_LESSONS : nil
    end

    def lesson
      return head :not_found unless params[:slug] == "portfolio" && params[:lesson].match?(/\A[1-6]\z/)

      @skill = all_skills.find { |skill| skill[:slug] == params[:slug] }
      @lessons = PORTFOLIO_LESSONS
      @lesson = @lessons[params[:lesson].to_i - 1]
      @previous_lesson = @lessons[@lesson[:number] - 2] if @lesson[:number] > 1
      @next_lesson = @lessons[@lesson[:number]] if @lesson[:number] < @lessons.length
    end

    private

    def all_skills
      SKILL_CATEGORIES.flat_map do |category|
        category[:skills].each_with_index.map do |(name, description, icon), index|
          portfolio = name == "Portfolio"
          {
            slug: name.parameterize,
            category: category[:key],
            category_name: category[:name],
            name: name,
            description: description,
            icon: icon,
            lessons: portfolio ? PORTFOLIO_LESSONS.length : 7 + (index % 4),
            duration: portfolio ? "26 min" : "#{24 + (index % 5) * 4} min"
          }
        end
      end
    end
  end
end
