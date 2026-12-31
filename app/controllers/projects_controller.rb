class ProjectsController < ApplicationController
  PROJECT_FILTERS = %w[active archived all].freeze
  PROJECT_DASHBOARD_CACHE_TTL = 30.seconds
  PROJECT_STATS_CACHE_TTL = 45.seconds
  LEGACY_INBOX_PARAMS = %w[filter q assignee group_uuid event_uuid tab frame_scope frame].freeze

  include ProjectInboxData
  include ProjectEventDetailData
  include ProjectScope
  include ProjectsControllerData
  include Projects::Creation
  include ProjectSettingsPages

  before_action :authenticate_user!
  before_action :set_accessible_project, only: [ :show, :inbox ]
  before_action :set_owned_project, only: [ :edit, :update, :archive, :restore ]

  def index
    accessible = current_user.accessible_projects
    @project_filter = params[:filter].presence_in(PROJECT_FILTERS) || "active"
    @project_filter_counts = project_filter_counts(accessible)
    @projects = filtered_projects(accessible, @project_filter).order(created_at: :desc).to_a
    project_ids    = @projects.map(&:id)
    @project_stats = project_ids.any? ? cached_project_stats(project_ids) : {}
    @projects_overview = projects_overview(@projects, @project_stats)
  end

  def show
    if legacy_inbox_request?
      render_project_inbox
      return
    end

    @counts = inbox_counts(@project, viewer: current_user)
    if ProjectExperience.for(@project).supports?(:mobile)
      @mobile_overview = ProjectMobileOverview.new(@project).call
      return
    end

    dashboard_metrics = project_dashboard_metrics(@project)
    @insights_payload = ProjectInsights.shell_payload(
      @project,
      endpoint: insights_data_project_path(@project),
      window: ProjectInsights::DEFAULT_WINDOW,
      storage_key: "logister.project-overview-insights.#{@project.uuid}"
    )
    @db_stats = dashboard_metrics[:db_stats]
    @transaction_stats = dashboard_metrics[:transaction_stats]
    @request_span_count_last_24h = @project.trace_spans
                                            .where(kind: TraceSpan::ROOT_KINDS, started_at: 24.hours.ago..)
                                            .count
  end

  def inbox
    render_project_inbox
  end

  # Editing lives in Settings › General; this stays for old links and bookmarks.
  def edit
    redirect_to settings_general_project_path(@project), status: :moved_permanently
  end

  def update
    if @project.update(project_update_params)
      flash_settings_banner("#{@project.name} is saved", "People see the new details the next time they open a page.")
      redirect_to settings_general_project_path(@project), status: :see_other
    else
      # The refused values stay in the form; the page around it shows what is saved.
      @draft = @project
      @project = current_user.projects.find(@draft.id)
      render_settings_page(:general, status: :unprocessable_content)
    end
  end

  def archive
    @project.archive!
    flash_settings_banner("#{@project.name} is archived",
                          "It accepts no new data, sends no alerts and its API keys are revoked. Restore it from this page whenever you like.")
    redirect_to settings_general_project_path(@project), status: :see_other
  end

  def restore
    if @project.purge_pending?
      redirect_to settings_general_project_path(@project),
                  alert: "#{@project.name} was not restored. It is being deleted, and that can’t be undone.", status: :see_other
      return
    end

    @project.restore!
    flash_settings_banner("#{@project.name} is active again",
                          "It is back on dashboards and its alerts are on. It can receive data once it has a new API key, because archiving revoked the old ones.")
    redirect_to settings_project_path(@project), status: :see_other
  end
end
