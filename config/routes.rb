Rails.application.routes.draw do
  docs_redirect = lambda do |path|
    redirect(status: 301) do |_params, _request|
      "#{InstanceConfiguration.value('general.docs_url').to_s.chomp('/')}#{path}"
    end
  end

  devise_for :users, skip: :registrations, controllers: {
    sessions: "users/sessions",
    passwords: "users/passwords",
    confirmations: "users/confirmations",
    unlocks: "users/unlocks"
  }
  # Devise's registration routes for signing up only. Name, email and password
  # change on My account. There is no DELETE /users: self-service account deletion
  # has no UI and cannot remove an owner's projects or the installation claimant.
  # Admins delete accounts from Admin -> Users.
  devise_scope :user do
    get "users/cancel", to: "users/registrations#cancel", as: :cancel_user_registration
    get "users/sign_up", to: "users/registrations#new", as: :new_user_registration
    post "users", to: "users/registrations#create", as: :user_registration
  end
  root "home#show"
  get "setup", to: "instance_setup#new", as: :instance_setup
  post "setup", to: "instance_setup#create"
  get "docs", to: docs_redirect.call("/")
  get "docs/getting-started", to: docs_redirect.call("/getting-started/")
  get "docs/product", to: docs_redirect.call("/product/")
  get "docs/metrics", to: docs_redirect.call("/metrics/")
  get "docs/self-hosting", to: docs_redirect.call("/self-hosting/")
  get "docs/local-development", to: docs_redirect.call("/local-development/")
  get "docs/deployment", to: docs_redirect.call("/deployment/")
  get "docs/github-app", to: docs_redirect.call("/github-app/")
  get "docs/clickhouse", to: docs_redirect.call("/clickhouse/")
  get "docs/http-api", to: docs_redirect.call("/http-api/")
  get "docs/api-reference", to: docs_redirect.call("/api-reference/")
  get "docs/cli", to: docs_redirect.call("/cli/")
  get "docs/integrations/ruby", to: docs_redirect.call("/integrations/ruby/")
  get "docs/integrations/javascript", to: docs_redirect.call("/integrations/javascript/")
  get "docs/integrations/cfml", to: docs_redirect.call("/integrations/cfml/")
  get "docs/integrations/python", to: docs_redirect.call("/integrations/python/")
  get "docs/integrations/dotnet", to: docs_redirect.call("/integrations/dotnet/")
  get "robots.txt", to: "home#robots", defaults: { format: :text }
  get "sitemap.xml", to: "home#sitemap", defaults: { format: :xml }
  get "about", to: "home#about"
  get "privacy", to: "home#privacy"
  get "cookies", to: "home#cookies"
  get "terms", to: "home#terms"
  get "notification_preferences/unsubscribe/:token", to: "project_notification_preferences#confirm_unsubscribe", as: :unsubscribe_notification_preferences
  post "notification_preferences/unsubscribe/:token", to: "project_notification_preferences#unsubscribe"

  get "dashboard", to: "dashboard#index"
  get "dashboard/explorer", to: "dashboard#explorer", as: :dashboard_explorer
  get "dashboard/events", to: "dashboard_events#index", as: :dashboard_events
  post "notifications/dismiss", to: "notifications#dismiss", as: :dismiss_notification
  get "health/clickhouse", to: "health#clickhouse"
  get "health/release", to: "health#release"
  get "github/setup", to: "github/setup#show", as: :github_setup
  post "github/webhooks", to: "github/webhooks#create", as: :github_webhooks
  get "cli/device", to: "cli_device_authorizations#show", as: :cli_device_authorization
  post "cli/device", to: "cli_device_authorizations#update"
  resource :account, only: [ :show, :update ], controller: "users/accounts"
  resource :account_password, path: "account/password", only: [ :show, :update ], controller: "users/account_passwords"
  delete "account/cli-sessions", to: "users/cli_access_tokens#destroy_all", as: :account_cli_sessions
  delete "account/cli-sessions/:uuid", to: "users/cli_access_tokens#destroy", as: :account_cli_session
  # Where these settings lived before My account.
  %w[profile profile/edit users/edit account/security].each { |path| get path, to: redirect("/account"), as: nil }

  match "api/cookie-banner/v1/*proxy_path",
        to: "cookie_banner_proxy#show",
        via: [ :get, :post ],
        format: false,
        as: :cookie_banner_proxy

  namespace :admin do
    root to: "overview#show"

    # First-run setup, which a new installation finishes before anything else.
    get "setup", to: "first_run_setups#start", as: :first_run_setup
    get "setup/:step", to: "first_run_setups#show", as: :first_run_setup_step, constraints: { step: /address|jobs|done/ }
    patch "setup/:step", to: "first_run_setups#update", constraints: { step: /address|jobs/ }

    # Tasks. The address without a step starts one afresh.
    get "email/setup", to: "email_setups#start", as: :email_setup
    get "email/setup/:step", to: "email_setups#show", as: :email_setup_step, constraints: { step: /server|sign-in|test|done/ }
    patch "email/setup/:step", to: "email_setups#update", constraints: { step: /server|sign-in|test/ }
    get "email/test", to: "email_tests#show", as: :email_test
    post "email/test", to: "email_tests#create"
    post "email/restore", to: "email_restores#create", as: :email_restore

    get "archive-storage/setup", to: "archive_storage_setups#start", as: :archive_storage_setup
    get "archive-storage/setup/:step", to: "archive_storage_setups#show", as: :archive_storage_setup_step, constraints: { step: /bucket|access|done/ }
    patch "archive-storage/setup/:step", to: "archive_storage_setups#update", constraints: { step: /bucket|access/ }

    get "github/setup", to: "github_setups#start", as: :github_setup
    get "github/setup/:step", to: "github_setups#show", as: :github_setup_step, constraints: { step: /app|keys|done/ }
    patch "github/setup/:step", to: "github_setups#update", constraints: { step: /app|keys/ }

    get "analytics/move", to: "analytics_moves#start", as: :analytics_move
    get "analytics/move/:step", to: "analytics_moves#show", as: :analytics_move_step, constraints: { step: /connect|prepare|copy|history|switch|done/ }
    patch "analytics/move/:step", to: "analytics_moves#update", constraints: { step: /connect|prepare|copy|history|switch/ }
    delete "analytics/clickhouse", to: "analytics_moves#destroy", as: :analytics_clickhouse
    post "analytics/tables", to: "analytics_tables#create", as: :analytics_tables

    # Opens the settings of the project chosen on the API rate limits page.
    get "rate-limits/project", to: "project_rate_limits#show", as: :project_rate_limit

    patch "monitoring/project", to: "self_monitoring_projects#update", as: :self_monitoring_project

    # Addresses from before the settings had their own pages.
    get "installation", to: "former_addresses#index", as: :installation
    get "installation/:section", to: "former_addresses#show", as: :installation_section

    resources :users, only: [ :index, :show, :destroy ], param: :uuid do
      member do
        patch :confirm
        post :resend_confirmation
      end
    end

    constraints page: /instance|jobs|sign-up|email|analytics|archive-storage|rate-limits|github|site|monitoring/ do
      get ":page", to: "settings_pages#show", as: :settings_page
      patch ":page", to: "settings_pages#update"
      patch ":page/setting", to: "immediate_changes#update", as: :immediate_change
    end
  end

  get "projects/new/quick", to: "projects#quick", as: :new_project_quick
  get "projects/new/:step", to: "project_creation_steps#show", as: :new_project_step,
      constraints: { step: Regexp.union(ProjectCreationWizard::CREATION_STEPS) }

  resources :projects, only: [ :index, :show, :new, :create, :edit, :update ], param: :uuid do
    member do
      get :inbox
      patch :archive
      patch :restore
      get :setup, to: "project_setup#show"
      get :setup_chip, to: "project_setup_chips#show"
      get "walkthroughs/:key", to: "project_walkthroughs#index", as: :walkthrough
      get "walkthroughs/:key/:step", to: "project_walkthroughs#show", as: :walkthrough_step
      setup_groups = Regexp.union(ProjectSetupCatalog::GROUPS.map { |group| group.key.to_s })
      get "setup/:group", to: "project_setup_steps#index", as: :setup_group, constraints: { group: setup_groups }
      get "setup/:group/:step", to: "project_setup_steps#show", as: :setup_step, constraints: { group: setup_groups }
      get "setup/:group/:step/verification", to: "project_setup_steps#verification", as: :setup_step_verification, constraints: { group: setup_groups }
      delete "", to: "project_deletions#create", as: nil
      get :settings, to: "project_settings#show"
      get "settings/general", to: "project_settings#general", as: :settings_general
      get "settings/general/delete", to: "project_deletions#new", as: :settings_general_delete
      get "settings/people", to: "project_settings#people", as: :settings_people
      get "settings/people/invite", to: "project_memberships#new", as: :settings_people_invite
      get "settings/keys", to: "project_settings#keys", as: :settings_keys
      get "settings/keys/new", to: "api_keys#new", as: :settings_keys_new
      get "settings/keys/copy", to: "api_keys#copy", as: :settings_keys_copy
      get "settings/keys/revoked", to: "api_keys#revoked", as: :settings_keys_revoked
      get "settings/source", to: "project_settings#source", as: :settings_source
      get "settings/source/connect", to: "project_source_connections#account", as: :settings_source_connect
      get "settings/source/connect/repositories", to: "project_source_connections#repositories", as: :settings_source_connect_repositories
      post "settings/source/connect/repositories", to: "project_source_connections#connect", as: nil
      post "settings/source/connect/sync", to: "project_source_connections#sync", as: :settings_source_connect_sync
      get "settings/source/connect/paths", to: "project_source_connections#paths", as: :settings_source_connect_paths
      patch "settings/source/connect/paths", to: "project_source_connections#save_paths", as: nil
      get "settings/source/add", to: "project_source_repositories#new", as: :settings_source_add
      get "settings/source/access", to: "project_settings#source_access", as: :settings_source_access
      get "settings/source/repositories/:repository_uuid", to: "project_source_repositories#show", as: :settings_source_repository
      get "settings/store", to: "project_settings#store", as: :settings_store
      get "settings/store/connect", to: "project_integration_settings#edit", as: :settings_store_connect
      get "settings/links", to: "project_links#index", as: :settings_links
      get "settings/links/new", to: "project_links#new", as: :settings_links_new
      get "settings/links/new/environments", to: "project_links#environments", as: :settings_links_new_environments
      get "settings/data", to: "project_settings#data", as: :settings_data
      get "settings/data/coverage", to: "project_settings#data_coverage", as: :settings_data_coverage
      get "settings/data/archives", to: "project_settings#data_archives", as: :settings_data_archives
      get "settings/data/periods/:kind", to: "project_retention_policies#edit", as: :settings_data_period
      get "settings/notifications", to: "project_settings#notifications", as: :settings_notifications
      get "settings/notifications/:rule", to: "project_notification_preferences#edit", as: :settings_notifications_rule
      get "settings/limits", to: "project_settings#limits", as: :settings_limits
      get "settings/limits/change", to: "project_rate_limits#edit", as: :settings_limits_change
      patch :correlation_setting, to: "project_links#update"
      get "insights/data", to: "project_insights#data", as: :insights_data
      get :insights, to: "project_insights#show"
      get :performance, to: "project_performance#show"
      get :releases, to: "project_releases#index"
      get :artifacts, to: "project_artifacts#index"
      get "performance/request-breakdown", to: "project_performance#request_breakdown", as: :performance_request_breakdown
      get "performance/database-load", to: "project_performance#database_load", as: :performance_database_load
      get "performance/transactions", to: "project_performance#transactions", as: :performance_transactions
      get :monitors, to: "project_monitors#show"
      get :deployments, to: "project_deployments#index"
      get "deployments/release-health", to: "project_deployments#release_health", as: :deployments_release_health
      get :activity, to: "project_activity#show"
      get :connections, to: "project_connections#index"
      get :archives, to: "project_archives#show"
    end
    get :project_links, to: "project_links#moved"
    resources :project_links, only: [ :create, :destroy ], param: :uuid
    resources :requests, only: :show, controller: "project_requests", param: :uuid
    resources :api_keys, only: [ :create, :destroy ], param: :uuid
    resources :setup_skips, only: [ :create, :destroy ], controller: "project_setup_skips", param: :key
    resources :project_memberships, only: [ :create, :update, :destroy ], param: :uuid
    resources :source_repositories, only: [ :create, :update, :destroy ], controller: "project_source_repositories", param: :uuid
    post "github/installations/:uuid/sync", to: "github/installations#sync", as: :github_installation_sync
    resources :github_installation_links, only: [ :create, :destroy ], controller: "github/project_installations", param: :uuid
    resource :integration_setting, only: [ :update, :destroy ], controller: "project_integration_settings", as: :integration_setting
    post "integration_setting/import", to: "project_integration_settings#import", as: :integration_setting_import
    resources :android_mapping_files, only: [ :create, :destroy ], param: :uuid
    resources :apple_symbol_artifacts, only: [ :create, :destroy ], param: :uuid do
      post :process_artifact, on: :member, path: "process"
    end
    resource :notification_preference, only: [ :update ], controller: "project_notification_preferences", as: :notification_preference
    resource :retention_policy, only: [ :update ], controller: "project_retention_policies", as: :retention_policy
    resource :rate_limit, only: [ :update, :destroy ], controller: "project_rate_limits", as: :rate_limit
    resources :check_in_monitors, only: [ :update ], controller: "project_monitors", path: "monitors"
    resources :events, only: [ :index, :show ], controller: "project_events", param: :uuid do
      post :original_evidence, on: :member
      get :correlations, on: :member, to: "project_correlations#show"
    end

    resources :error_groups, only: [], param: :uuid do
      resource :assignment, only: [ :update, :destroy ], controller: "error_group_assignments"
      resources :external_links, only: [ :create, :destroy ], controller: "error_group_external_links", param: :uuid
      resource :github_issue, only: :create, controller: "github/issues"

      member do
        get :export
        patch :resolve
        patch :ignore
        patch :archive
        patch :reopen
      end
    end
  end

  resources :project_purges, only: :show do
    post :retry, on: :member
  end

  namespace :api do
    namespace :v1 do
      namespace :cli do
        get :capabilities, to: "capabilities#show"
        get :session, to: "sessions#show"
        resources :device_authorizations, only: :create do
          post :token, on: :collection
        end
        resources :projects, only: [ :index, :show ], param: :uuid do
          member do
            get :summary, to: "project_summaries#show"
          end
        end
        get "projects/:project_uuid/events", to: "events#index"
        get "projects/:project_uuid/events/:uuid", to: "events#show"
        get "projects/:project_uuid/events/:uuid/correlations", to: "correlations#show"
        get "projects/:project_uuid/traces", to: "traces#index"
        get "projects/:project_uuid/traces/:trace_id", to: "traces#show"
        get "projects/:project_uuid/error_groups", to: "error_groups#index"
        get "projects/:project_uuid/error_groups/:uuid", to: "error_groups#show"
        get "projects/:project_uuid/error_groups/:uuid/export", to: "error_groups#export"
        get "projects/:project_uuid/error_groups/:uuid/context", to: "error_groups#context"
        get "projects/:project_uuid/monitors", to: "monitors#index"
        get "projects/:project_uuid/monitors/:uuid", to: "monitors#show"
        get "projects/:project_uuid/deployments", to: "deployments#index"
        get "projects/:project_uuid/deployments/:uuid", to: "deployments#show"
        get "projects/:project_uuid/insights", to: "insights#show"
        get "projects/:project_uuid/metrics/catalog", to: "metrics#catalog"
        get "projects/:project_uuid/metrics/query", to: "metrics#query"
        post "projects/:project_uuid/artifacts/android-mapping", to: "artifacts#android_mapping"
        post "projects/:project_uuid/artifacts/apple-dsym", to: "artifacts#apple_dsym"
      end

      resources :ingest_events, only: :create do
        post :batch, on: :collection
      end
      resources :check_ins, only: :create
      resources :deployments, only: :create
      resources :mobile_ingest_tokens, only: :create
    end
  end

  # Sample screens for the shared settings pieces, with made-up data. They are
  # routed in development and test only, never in production.
  if Rails.env.local?
    namespace :dev do
      get "settings-kit", to: "settings_kit#show", as: :settings_kit
      get "settings-kit/page", to: "settings_kit#page", as: :settings_kit_page
      patch "settings-kit/draft", to: "settings_kit#save_draft", as: :settings_kit_draft
      patch "settings-kit/setting", to: "settings_kit#save_setting", as: :settings_kit_setting
      delete "settings-kit/removal", to: "settings_kit#remove", as: :settings_kit_removal
      get "settings-kit/task/:step", to: "settings_kit#task", as: :settings_kit_task
      post "settings-kit/task/:step", to: "settings_kit#advance_task"
      get "settings-kit/done", to: "settings_kit#finish", as: :settings_kit_finish
    end
  end

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker
end
