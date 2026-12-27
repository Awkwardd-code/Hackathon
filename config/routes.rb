Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check
  get "health", to: "health#show"
  get "health/ready", to: "health#ready"
  get "health/live", to: "health#live"
  root "home#index"

  scope module: :public do
    resources :hackathons, only: [ :index, :show ]
    resources :organizations, only: [ :index, :show ]
    resources :announcements, only: [ :index, :show ]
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
    {
      "about" => [ "about", "about" ],
      "contact" => [ "contact", "contact" ],
      "community" => [ "community", "community" ],
      "partnerships" => [ "partnerships", "partnerships" ],
      "press" => [ "press", "press" ],
      "privacy-policy" => [ "privacy", "privacy_policy" ],
      "terms-and-conditions" => [ "terms", "terms_and_conditions" ],
      "cookie-policy" => [ "cookies", "cookie_policy" ],
      "community-guidelines" => [ "community_guidelines", "community_guidelines" ],
      "intellectual-property" => [ "intellectual_property", "intellectual_property" ],
      "refund-policy" => [ "refunds", "refund_policy" ],
      "accessibility" => [ "accessibility", "accessibility" ],
      "security" => [ "security", "security" ],
      "security/report" => [ "security_report", "security_report" ],
      "responsible-disclosure" => [ "responsible_disclosure", "responsible_disclosure" ],
      "status" => [ "status", "status" ]
    }.each do |path, (page, route_name)|
      get path, to: "pages#show", defaults: { page: page }, as: route_name
    end
    get "privacy", to: "pages#show", defaults: { page: "privacy" }, as: :privacy
    get "terms", to: "pages#show", defaults: { page: "terms" }, as: :terms
    get "code-of-conduct", to: "pages#show", defaults: { page: "community_guidelines" }, as: :code_of_conduct
    get "faq", to: "faqs#index", as: :faq
    get "help-center", to: "help_center#index", as: :help_center
    get "help-center/articles/:slug", to: "help_center#show", as: :help_article
    get "getting-started", to: "guides#index", as: :getting_started
    get "sitemap.xml", to: "sitemaps#xml", as: :sitemap_xml
    get "sitemap", to: "sitemaps#show", as: :sitemap
  end

  get "login", to: "authentication/sessions#new", as: :login
  get "register", to: "authentication/registrations#new", as: :register
  get "register/account-type", to: "authentication/registrations#account_type", as: :registration_account_type
  get "register/success", to: "authentication/registrations#success", as: :registration_success
  get "verify-email", to: "authentication/sessions#verify_email", as: :verify_email
  get "forgot-password", to: "authentication/password_resets#new", as: :forgot_password
  get "reset-password", to: "authentication/password_resets#edit", as: :reset_password
  post "login", to: "authentication/sessions#create"
  post "register", to: "authentication/registrations#create"
  post "verify-email", to: "authentication/sessions#verify_email_create"
  post "verify-email/resend", to: "authentication/sessions#resend_verification", as: :resend_verification
  post "forgot-password", to: "authentication/password_resets#create"
  patch "reset-password", to: "authentication/password_resets#update"
  get "auth/google_oauth2/callback", to: "authentication/google_oauth#callback"
  get "auth/failure", to: "authentication/google_oauth#failure"
  post "media", to: "media#create", as: :media
  get "media/:id", to: "media#show", as: :media_file
  delete "media/:id", to: "media#destroy", as: :media_asset

  namespace :authentication do
    delete "sign-out", to: "sessions#destroy", as: :sign_out
    get "account/approval-pending", to: "sessions#approval_pending", as: :account_approval_pending
    get "account/security", to: "account_security#show", as: :account_security
    delete "account/security/sessions/:id", to: "account_security#destroy_session", as: :account_security_session
    delete "account/security/sessions", to: "account_security#destroy_other_sessions", as: :account_security_sessions
  end

  namespace :participant do
    resource :dashboard, only: :show
    resources :profiles, only: [ :show, :edit, :update ]
    resources :hackathons, only: [ :index ]
    get "hackathons/:hackathon_id/registration", to: "registrations#new", as: :new_hackathon_registration
    post "hackathons/:hackathon_id/registrations", to: "registrations#create", as: :hackathon_registrations
    resources :registrations, only: [ :show, :destroy ]
    resources :teams, controller: "teams" do
      member do
        post :invite
        post :leave
        delete "invitations/:invitation_id", action: :cancel_invitation, as: :cancel_invitation
        delete "members/:member_id", action: :remove_member, as: :remove_member
        post "members/:member_id/transfer-leadership", action: :transfer_leadership, as: :transfer_leadership
      end
    end
    get "team-invitations/token/:token", to: "team_invitations#confirm", as: :team_invitation_confirmation
    post "team-invitations/token/:token/accept", to: "team_invitations#accept_token", as: :accept_team_invitation_token
    post "team-invitations/:id/accept", to: "team_invitations#accept", as: :accept_team_invitation
    post "team-invitations/:id/reject", to: "team_invitations#reject", as: :reject_team_invitation
    resources :projects
    resources :submissions, only: [ :index, :show ]
    post "projects/:project_id/submissions", to: "submissions#create", as: :project_submissions
    post "submissions/:id/resubmit", to: "submissions#resubmit", as: :resubmit_submission
    post "submissions/:id/withdraw", to: "submissions#withdraw", as: :withdraw_submission
    resources :achievements, only: [ :index ]
    resources :notifications, only: [ :index ]
  end

  scope "/dashboard", as: :dashboard, module: :participant do
    get "/", to: "workspace#show", as: :root
    get "hackathons", to: "workspace#hackathons", as: :hackathons
    get "hackathons/:id", to: "workspace#hackathon", as: :hackathon
    get "registrations", to: "workspace#registrations", as: :registrations
    get "teams", to: "workspace#teams", as: :teams
    get "projects", to: "workspace#projects", as: :projects
    get "submissions", to: "workspace#submissions", as: :submissions
    get "learning", to: "workspace#learning", as: :learning
    get "achievements", to: "workspace#achievements", as: :achievements
    get "careers", to: "workspace#careers", as: :careers
    get "bounties", to: "workspace#bounties", as: :bounties
    get "activity", to: "workspace#activity", as: :activity
    get "notifications", to: "workspace#notifications", as: :notifications
    patch "notifications/:id/read", to: "workspace#mark_notification_read", as: :notification_read
    patch "notifications/read", to: "workspace#mark_all_notifications_read", as: :notifications_read
    delete "notifications/:id", to: "workspace#destroy_notification", as: :notification
    get "profile", to: "workspace#profile", as: :profile
    patch "profile", to: "workspace#update_profile"
    get "settings", to: "workspace#settings", as: :settings
    patch "settings", to: "workspace#update_settings"
    get "security", to: "workspace#security", as: :security
    delete "security/sessions/:id", to: "workspace#destroy_session", as: :security_session
    delete "security/sessions", to: "workspace#destroy_other_sessions", as: :security_sessions
  end

  namespace :organization, module: :organizations do
    get "dashboard", to: "workspaces#show", defaults: { page: "overview" }, as: :dashboard
    get "hackathons", to: "workspaces#show", defaults: { page: "hackathons" }
    get "hackathons/new", to: "workspaces#show", defaults: { page: "hackathon_new" }, as: :new_hackathon
    get "hackathons/:id/edit", to: "workspaces#show", defaults: { page: "hackathon_edit" }, as: :edit_hackathon
    get "hackathons/:id", to: "workspaces#show", defaults: { page: "hackathon_detail" }, as: :hackathon
    resources :hackathons, only: [ :create, :update, :destroy ], controller: "hackathons" do
      member do
        get :preview
        post :submit
        post :publish
        post :cancel
      end
    end
    patch "profile", to: "workspaces#update_profile"
    patch "settings", to: "workspaces#update_settings"
    resources :announcements, only: [ :create, :update, :destroy ], controller: "announcements"
    resources :invitations, only: [ :create, :destroy ], controller: "invitations"
    resources :members, only: [ :update, :destroy ], controller: "members"
    get "invitations/:token/accept", to: "invitations#confirm", as: :confirm_invitation
    post "invitations/:token/accept", to: "invitations#accept", as: :accept_invitation
    get "team-members", to: "workspaces#show", defaults: { page: "team_members" }
    get "registrations/export", to: "workspaces#export_registrations", as: :export_registrations
    get "registrations", to: "workspaces#show", defaults: { page: "registrations" }
    get "registrations/:id", to: "workspaces#show", defaults: { page: "registration_detail" }, as: :registration
    get "participants", to: "workspaces#show", defaults: { page: "participants" }
    get "teams", to: "workspaces#show", defaults: { page: "teams" }
    get "invitations", to: "workspaces#show", defaults: { page: "invitations" }
    get "submissions", to: "workspaces#show", defaults: { page: "submissions" }
    get "submissions/export", to: "workspaces#export_submissions", as: :export_submissions
    get "submissions/:id", to: "workspaces#show", defaults: { page: "submission_detail" }, as: :submission
    post "submissions/:id/request-revision", to: "workspaces#request_submission_revision", as: :request_submission_revision
    get "judges", to: "workspaces#show", defaults: { page: "judges" }
    get "judging", to: "workspaces#show", defaults: { page: "judging" }
    get "results", to: "workspaces#show", defaults: { page: "results" }
    get "announcements", to: "workspaces#show", defaults: { page: "announcements" }
    get "analytics", to: "workspaces#show", defaults: { page: "analytics" }
    get "profile", to: "workspaces#show", defaults: { page: "profile" }
    get "verification", to: "workspaces#show", defaults: { page: "verification" }
    get "settings", to: "workspaces#show", defaults: { page: "settings" }
    get "notifications", to: "workspaces#show", defaults: { page: "notifications" }
    get "security", to: "workspaces#show", defaults: { page: "security" }
    get "help", to: "workspaces#show", defaults: { page: "help" }
    post "logout", to: "workspaces#logout", as: :logout
  end

  namespace :judge, module: :judging do
    get "dashboard", to: "workspaces#show", defaults: { page: "overview" }, as: :dashboard
    get "hackathons", to: "workspaces#show", defaults: { page: "hackathons" }
    get "submissions", to: "workspaces#show", defaults: { page: "submissions" }
    get "submissions/:id", to: "workspaces#show", defaults: { page: "submission_detail" }, as: :submission
    get "submissions/:id/review", to: "workspaces#show", defaults: { page: "review" }, as: :submission_review
    get "submissions/:id/flag", to: "workspaces#show", defaults: { page: "flag" }, as: :submission_flag
    get "reviews/completed", to: "workspaces#show", defaults: { page: "completed_reviews" }
    get "revisions", to: "workspaces#show", defaults: { page: "revisions" }
    get "statistics", to: "workspaces#show", defaults: { page: "statistics" }
    get "history", to: "workspaces#show", defaults: { page: "history" }
    get "profile", to: "workspaces#show", defaults: { page: "profile" }
    patch "profile", to: "workspaces#update_profile"
    get "availability", to: "workspaces#show", defaults: { page: "availability" }
    patch "availability", to: "workspaces#update_availability"
    get "notifications", to: "workspaces#show", defaults: { page: "notifications" }
    get "settings", to: "workspaces#show", defaults: { page: "settings" }
    get "help", to: "workspaces#show", defaults: { page: "help" }
    post "logout", to: "workspaces#logout", as: :logout
    resources :evaluations, only: [ :create, :update ]
  end

  resources :teams do
    resources :team_members, only: [ :index, :create, :destroy ]
  end
  resources :submissions

  namespace :admin do
    root to: "dashboard#show"
    get "dashboard", to: "dashboard#show", as: :dashboard
    get "platform/overview", to: "dashboard#show", as: :platform_overview

    resources :users, only: [ :index, :show ] do
      patch :role, on: :member, action: :update_role
      patch :status, on: :member, action: :update_status
    end
    get "participants", to: "users#index", defaults: { role_filter: "participant" }, as: :participants
    get "administrators", to: "users#index", defaults: { role_filter: "administrator" }, as: :administrators
    get "team", to: "users#index", defaults: { role_filter: "administrator" }, as: :team

    resources :organizations, only: [ :index, :show ]
    post "organizations/:id/approve", to: "organizations#approve", as: :approve_organization
    post "organizations/:id/reject", to: "organizations#reject", as: :reject_organization
    get "hackathons/pending", to: "hackathons#pending", as: :pending_hackathons
    resources :hackathons, only: [ :index, :show ]
    post "hackathons/:id/approve", to: "hackathons#approve", as: :approve_hackathon
    post "hackathons/:id/request_changes", to: "hackathons#request_changes", as: :request_hackathon_changes
    post "hackathons/:id/reject", to: "hackathons#reject", as: :reject_hackathon
    resources :judges, only: [ :index, :show ]

    get "projects", to: "workspace#show", defaults: { page: "projects" }, as: :projects
    get "projects/:id", to: "workspace#show", defaults: { page: "project_detail" }, as: :project_detail
    get "platform/configuration", to: "workspace#show", defaults: { page: "platform_configuration" }, as: :platform_configuration
    get "platform/features", to: "workspace#show", defaults: { page: "feature_management" }, as: :feature_management
    get "platform/maintenance", to: "workspace#show", defaults: { page: "maintenance_mode" }, as: :maintenance_mode

    get "registrations", to: "workspace#show", defaults: { page: "registrations" }, as: :registrations
    get "teams", to: "workspace#show", defaults: { page: "teams" }, as: :teams
    get "teams/:id", to: "workspace#show", defaults: { page: "team_detail" }, as: :team_detail
    get "submissions", to: "workspace#show", defaults: { page: "submissions" }, as: :submissions
    get "submissions/:id", to: "workspace#show", defaults: { page: "submission_detail" }, as: :submission_detail
    post "submissions/:id/request-revision", to: "workspace#request_submission_revision", as: :request_submission_revision
    get "submission-reports", to: "workspace#show", defaults: { page: "submission_reports" }, as: :submission_reports

    get "judging/applications", to: "workspace#show", defaults: { page: "judge_applications" }, as: :judge_applications
    get "judging/assignments", to: "workspace#show", defaults: { page: "judge_assignments" }, as: :judge_assignments
    get "judging/reviews", to: "workspace#show", defaults: { page: "review_monitoring" }, as: :review_monitoring
    get "judging/revisions", to: "workspace#show", defaults: { page: "revision_requests" }, as: :revision_requests

    get "reports", to: "workspace#show", defaults: { page: "reports" }, as: :reports
    get "moderation/content", to: "workspace#show", defaults: { page: "content_moderation" }, as: :content_moderation
    get "moderation/violations", to: "workspace#show", defaults: { page: "user_violations" }, as: :user_violations
    get "moderation/ip-reports", to: "workspace#show", defaults: { page: "ip_reports" }, as: :ip_reports
    get "moderation/flagged-submissions", to: "workspace#show", defaults: { page: "submission_reports" }, as: :flagged_submissions
    get "moderation/history", to: "workspace#show", defaults: { page: "moderation_history" }, as: :moderation_history
    get "verification", to: "workspace#show", defaults: { page: "verification_center" }, as: :verification

    get "content", to: "workspace#show", defaults: { page: "content_center" }, as: :content
    get "content/homepage", to: "workspace#show", defaults: { page: "homepage_content" }, as: :homepage_content
    get "content/articles", to: "workspace#show", defaults: { page: "articles" }, as: :content_articles
    get "content/learning", to: "workspace#show", defaults: { page: "learning_content" }, as: :learning_content
    get "content/careers", to: "workspace#show", defaults: { page: "career_content" }, as: :career_content
    get "content/bounties", to: "workspace#show", defaults: { page: "bounty_content" }, as: :bounty_content
    get "content/faq", to: "workspace#show", defaults: { page: "faq_content" }, as: :faq_content
    get "content/help-center", to: "workspace#show", defaults: { page: "help_center_content" }, as: :help_center_content
    get "content/legal", to: "workspace#show", defaults: { page: "legal_documents" }, as: :legal_documents

    get "analytics", to: "workspace#show", defaults: { page: "analytics" }, as: :analytics
    get "analytics/users", to: "workspace#show", defaults: { page: "user_analytics" }, as: :user_analytics
    get "analytics/hackathons", to: "workspace#show", defaults: { page: "hackathon_analytics" }, as: :hackathon_analytics
    get "analytics/participation", to: "workspace#show", defaults: { page: "participation_analytics" }, as: :participation_analytics
    get "analytics/engagement", to: "workspace#show", defaults: { page: "engagement_analytics" }, as: :engagement_analytics
    get "analytics/financial", to: "workspace#show", defaults: { page: "financial_analytics" }, as: :financial_analytics
    get "analytics/custom", to: "workspace#show", defaults: { page: "custom_reports" }, as: :custom_reports
    get "reports-center", to: "workspace#show", defaults: { page: "reports_center" }, as: :reports_center

    get "communications/notifications", to: "workspace#show", defaults: { page: "notifications" }, as: :communications_notifications
    get "communications/announcements", to: "workspace#show", defaults: { page: "announcements" }, as: :communications_announcements
    get "support/contact-inquiries", to: "workspace#show", defaults: { page: "contact_inquiries" }, as: :contact_inquiries
    get "support", to: "workspace#show", defaults: { page: "support" }, as: :support

    get "security", to: "workspace#show", defaults: { page: "security_overview" }, as: :security
    get "security/reports", to: "workspace#show", defaults: { page: "security_reports" }, as: :security_reports
    get "security/sessions", to: "workspace#show", defaults: { page: "active_sessions" }, as: :security_sessions
    get "security/login-activity", to: "workspace#show", defaults: { page: "login_activity" }, as: :login_activity
    get "audit-logs", to: "workspace#show", defaults: { page: "audit_logs" }, as: :audit_logs
    get "system/health", to: "workspace#show", defaults: { page: "system_health" }, as: :system_health
    get "system/errors", to: "workspace#show", defaults: { page: "application_errors" }, as: :application_errors

    get "settings/profile", to: "workspace#show", defaults: { page: "admin_profile" }, as: :profile
    get "settings/roles", to: "workspace#show", defaults: { page: "roles_permissions" }, as: :roles_permissions
    get "settings/general", to: "workspace#show", defaults: { page: "general_settings" }, as: :general_settings
    patch "settings/general", to: "workspace#update_general_settings"
    get "settings/integrations", to: "workspace#show", defaults: { page: "integrations" }, as: :integrations
    get "system/backups", to: "workspace#show", defaults: { page: "backup_recovery" }, as: :backup_recovery
    patch "support/:id", to: "workspace#update_support_ticket", as: :support_ticket
    post "communications/notifications", to: "workspace#send_notification", as: :send_notification
  end
end
