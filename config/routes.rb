Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check
  root "home#index"

  scope module: :public do
    resources :hackathons, only: [:index, :show]
    resources :organizations, only: [:index, :show]
    resources :announcements, only: [:index, :show]
    get "skills", to: "skills#index"
    get "skills/:slug/lessons/:lesson", to: "skills#lesson", as: :skill_lesson
    get "skills/:slug", to: "skills#show", as: :skill
    get "careers", to: "careers#index", as: :careers
    get "careers/applications", to: "careers#applications", as: :career_applications
    get "careers/postings/new", to: "careers#new", as: :new_career_posting
    get "careers/:id", to: "careers#show", as: :career
    get "growth", to: "growth#index", as: :growth
    get "bounties", to: "bounties#index", as: :bounties
    get "bounties/new", to: "bounties#new", as: :new_bounty
    %w[contact privacy terms code-of-conduct sitemap].each do |page|
      get page, to: "pages#show"
    end
  end

  namespace :authentication do
    delete "sign-out", to: "sessions#destroy", as: :sign_out
    resources :sessions, only: [:new, :create, :destroy]
    resources :registrations, only: [:new, :create]
    resources :password_resets, only: [:new, :create, :edit, :update]
  end

  namespace :participant do
    resource :dashboard, only: :show
    resources :profiles, only: [:show, :edit, :update]
    resources :hackathons, only: [:index]
    resources :teams, only: [:index]
    resources :submissions, only: [:index, :show]
    resources :achievements, only: [:index]
    resources :notifications, only: [:index]
  end

  namespace :organization do
    resource :dashboard, only: :show
    resources :hackathons
    resources :participants, only: [:index, :show]
    resources :teams, only: [:index, :show]
    resources :problem_statements
    resources :judges
    resources :submissions, only: [:index, :show]
  end

  namespace :judge do
    resource :dashboard, only: :show
    resources :submissions, only: [:index, :show]
    resources :evaluations
  end

  resources :teams do
    resources :team_members, only: [:index, :create, :destroy]
  end
  resources :submissions

  namespace :admin do
    root to: "dashboard#show"
    resources :users
    resources :organizations
    resources :hackathons
    resources :judges
    resources :reports, only: [:index, :show]
  end
end
