# frozen_string_literal: true

# Everything the project settings Overview says, as data: one sentence of
# state, at most one next step, and every settings page the person may open
# with its current value in words.
#
# Pages are gated by the sections ProjectSettingsNavigation already allows, so
# a member, a project admin, the owner and an instance admin each get the rows
# they could reach before. The next step only ever names a settings page,
# never Setup, which keeps its own checklist.
#
# Each reader loads only what it needs, with a fixed number of small queries.
class ProjectSettingsOverview
  # A project that accepted data this recently is "live and receiving data".
  RECEIVING_WINDOW = 24.hours

  GROUPS = {
    project: "Project",
    connected: "Connected to",
    data: "Data",
    personal: "Only you",
    admins: "Logister admins"
  }.freeze

  # In display order. `section` is the ProjectSettingsNavigation section that
  # gates the page today.
  PAGES = [
    { key: :general, group: :project, title: "General", section: "general" },
    { key: :people, group: :project, title: "People", section: "team" },
    { key: :keys, group: :project, title: "API keys", section: "team" },
    { key: :source, group: :connected, title: "Source code", section: "integrations" },
    { key: :store, group: :connected, title: nil, section: "integrations" },
    { key: :links, group: :connected, title: "Linked projects", section: "connections" },
    { key: :data, group: :data, title: "Storage & retention", section: "data" },
    { key: :notifications, group: :personal, title: "My notifications", section: "notifications" },
    { key: :limits, group: :admins, title: "Rate limits", section: "admin" }
  ].freeze

  # The store or host page a project type gets. `recommended` marks the ones
  # worth a next step; the Cloudflare Pages connection only stores identifiers
  # for an importer that does not run yet.
  STORES = {
    "ios" => { title: "App Store", provider: :app_store_connect, recommended: true },
    "android" => { title: "Google Play", provider: :google_play, recommended: true },
    "cloudflare_pages" => { title: "Cloudflare Pages", provider: :cloudflare_pages, recommended: false }
  }.freeze

  # `key` is the page: :general, :people, :keys, :source, :store, :links,
  # :data, :notifications or :limits. `value` is the short current value
  # ("3 active"); `detail` is an optional second part ("used 2 minutes ago").
  Row = Data.define(:key, :group, :title, :value, :detail) do
    def page
      key
    end

    def full_value
      [ value, detail ].compact.join(" · ")
    end
  end

  Group = Data.define(:key, :title, :rows)

  # `page` is the settings page the button opens and `task` the task under it
  # (`:connect` for …/source/connect), or nil to open the page itself.
  # `remaining` and `total` count the recommended steps, this one included.
  NextStep = Data.define(:key, :title, :reason, :short_reason, :action_label, :page, :task, :remaining, :total)

  attr_reader :project, :user, :now

  def initialize(project:, user:, app_admin: false, now: Time.current)
    @project = project
    @user = user
    @app_admin = app_admin
    @now = now
  end

  # :deleting, :archived, :waiting (no data yet), :receiving or :quiet.
  def state
    @state ||= if project.purge_pending?
      :deleting
    elsif project.archived?
      :archived
    elsif latest_received_at.nil?
      :waiting
    elsif latest_received_at >= now - RECEIVING_WINDOW
      :receiving
    else
      :quiet
    end
  end

  # The one sentence of state.
  def sentence
    case state
    when :deleting then "#{project.name} is being deleted."
    when :archived then "#{project.name} is archived, so it accepts no new data and sends no alerts."
    when :waiting then "#{project.name} hasn’t received any data yet."
    when :receiving then "#{project.name} is live and receiving data."
    when :quiet then "#{project.name} last received data #{time_ago(latest_received_at)}."
    end
  end

  # A second sentence for people who manage the project ("3 people have
  # access, and events are kept for 30 days before they are archived."). Nil
  # for members, who cannot see people or retention.
  def detail
    return unless manager?

    access = people_count == 1 ? "1 person has access" : "#{count_in_words(people_count)} people have access"
    kept = "events are kept for #{days_in_words(retention_policy.hot_retention_days)}"
    "#{access}, and #{kept} before they are #{archived_first? ? 'archived' : 'removed'}."
  end

  # The first recommended step that is not done, or nil. Only people who
  # manage a live project get one.
  def next_step
    return @next_step if defined?(@next_step)

    steps = recommended_steps
    open = steps.reject { |step| step.fetch(:done) }
    @next_step = open.first&.then do |step|
      NextStep.new(**step.fetch(:step), remaining: open.size, total: steps.size)
    end
  end

  # Every page the person may open, in display order.
  def rows
    @rows ||= visible_pages.filter_map { |page| build_row(page) }
  end

  def row(key)
    rows.find { |row| row.key == key.to_sym }
  end

  # The rows under their headings, without empty groups.
  def groups
    rows.group_by(&:group).map do |key, group_rows|
      Group.new(key: key, title: GROUPS.fetch(key), rows: group_rows)
    end
  end

  def page_keys
    rows.map(&:key)
  end

  def owner?
    legacy_sections.include?("danger")
  end

  def manager?
    legacy_sections.include?("team")
  end

  def instance_admin?
    legacy_sections.include?("admin")
  end

  private

  def legacy_sections
    @legacy_sections ||= ProjectSettingsNavigation.new(project: project, user: user, app_admin: @app_admin).sections.keys
  end

  def visible_pages
    PAGES.select { |page| legacy_sections.include?(page.fetch(:section)) }
  end

  def build_row(page)
    key = page.fetch(:key)
    title = page.fetch(:title)
    if key == :store
      return unless store

      title = store.fetch(:title)
    end
    value, detail = send(:"#{key}_value")
    Row.new(key: key, group: page.fetch(:group), title: title, value: value, detail: detail)
  end

  # Row values. Each returns [value, detail].

  def general_value
    [ "#{project.name} · #{project.integration_label}", nil ]
  end

  def people_value
    [ "#{count_in_words(people_count)} #{'person'.pluralize(people_count)}", nil ]
  end

  def keys_value
    count, last_used_at = api_key_usage
    return [ "No active keys", nil ] if count.zero?

    [ "#{count_in_words(count)} active", last_used_at ? "used #{time_ago(last_used_at)}" : "not used yet" ]
  end

  def source_value
    names = source_repository_names
    return [ names.first, nil ] if names.one?
    return [ "#{count_in_words(names.size)} repositories", nil ] if names.any?
    return [ "Not connected", nil ] if github_app_configured?

    [ "Not available yet", "GitHub isn’t set up on this Logister" ]
  end

  def store_value
    return [ "Not connected", nil ] unless store_setting&.configured?

    [ "Connected", store_setting.external_project_name.presence ]
  end

  def links_value
    links = project_links
    return [ "Not linked", nil ] if links.empty?

    incoming = links.count { |_source_id, target_id| target_id == project.id }
    if links.one?
      peer_id = links.first.find { |id| id != project.id }
      return [ Project.where(id: peer_id).pick(:name), incoming == 1 ? "sends requests here" : "gets requests from here" ]
    end

    detail = if incoming == links.size
      "all send requests here"
    elsif incoming.zero?
      "all get requests from here"
    else
      "#{count_in_words(incoming)} #{incoming == 1 ? 'sends' : 'send'} requests here"
    end
    [ "#{count_in_words(links.size)} projects", detail ]
  end

  def data_value
    [ "Events kept #{days_in_words(retention_policy.hot_retention_days)}", archived_first? ? "archived first" : nil ]
  end

  def notifications_value
    preference = notification_preference
    return [ "Off", nil ] unless preference.delivers_any_alert?

    errors = if preference.first_occurrence_enabled? && preference.regression_enabled?
      "New and reopened errors"
    elsif preference.first_occurrence_enabled?
      "New errors"
    elsif preference.regression_enabled?
      "Reopened errors"
    end
    summary = "#{preference.digest_frequency} summary" if preference.digest_enabled?
    return [ errors, summary ] if errors
    return [ summary.capitalize, nil ] if summary && !other_alerts?(preference)

    [ "Other alerts only", summary ]
  end

  def limits_value
    requests = project.public_api_rate_limit_requests_effective(Project.default_public_api_rate_limit_requests)
    period = project.public_api_rate_limit_period_seconds_effective(Project.default_public_api_rate_limit_period_seconds)
    own = project.public_api_rate_limit_requests_override.present? ||
          project.public_api_rate_limit_period_seconds_override.present?
    [ own ? "Own limit" : "Instance default", "#{count_in_words(requests)} #{period_in_words(period)}" ]
  end

  # Next steps, in the order they are offered.

  def recommended_steps
    return [] unless manager? && %i[deleting archived].exclude?(state)

    [ key_step, source_step, store_step ].compact
  end

  def key_step
    {
      done: api_key_usage.first.positive?,
      step: {
        key: :create_key,
        title: "Create an API key",
        reason: "#{project.name} can’t receive data until an app sends it with a key. You name the key, then copy it once.",
        short_reason: "Apps need a key to send data here.",
        action_label: "Create a key",
        page: :keys,
        task: :new
      }
    }
  end

  # Not offered when the instance has no GitHub App: a project manager cannot
  # act on it, and the Source code row says so instead.
  def source_step
    connected = source_repository_names.any?
    return unless connected || github_app_configured?

    {
      done: connected,
      step: {
        key: :connect_source,
        title: "Connect your source code",
        reason: "Stack frames will open the exact line on GitHub. It takes about two minutes, and you choose which repositories Logister can read.",
        short_reason: "Stack traces then show the code around each line.",
        action_label: "Connect GitHub",
        page: :source,
        task: :connect
      }
    }
  end

  def store_step
    return unless store&.fetch(:recommended)

    name = store.fetch(:title)
    {
      done: store_setting&.configured? || false,
      step: {
        key: :connect_store,
        title: "Connect #{name}",
        reason: "#{name} reports then sit beside the crashes your app sends. An instance admin keeps the key on the server, and you enter the name of its variable.",
        short_reason: "#{name} reports then sit beside your crashes.",
        action_label: "Connect #{name}",
        page: :store,
        task: nil
      }
    }
  end

  # Data, loaded once each.

  def latest_received_at
    return @latest_received_at if defined?(@latest_received_at)

    @latest_received_at = project.ingest_events.order(created_at: :desc).limit(1).pick(:created_at)
  end

  def people_count
    @people_count ||= 1 + project.project_memberships.count
  end

  def api_key_usage
    @api_key_usage ||= begin
      count, last_used_at = project.api_keys.active.pick(Arel.sql("COUNT(*)"), Arel.sql("MAX(last_used_at)"))
      [ count.to_i, last_used_at ]
    end
  end

  def source_repository_names
    @source_repository_names ||= project.source_repositories.enabled.order(:full_name).pluck(:full_name)
  end

  def github_app_configured?
    return @github_app_configured if defined?(@github_app_configured)

    @github_app_configured = Logister::GithubAppConfig.configured?
  end

  def store
    STORES[project.integration_kind]
  end

  def store_setting
    return @store_setting if defined?(@store_setting)

    @store_setting = store && project.integration_settings.find_by(provider: store.fetch(:provider).to_s)
  end

  def project_links
    @project_links ||= ProjectLink.touching(project).order(:id).pluck(:source_project_id, :target_project_id)
  end

  def retention_policy
    @retention_policy ||= project.retention_policy || ProjectRetentionPolicy.new
  end

  def archived_first?
    retention_policy.archive_enabled? && retention_policy.archive_before_delete?
  end

  def notification_preference
    @notification_preference ||= ProjectNotificationPreference.find_by(user: user, project: project) ||
                                 ProjectNotificationPreference.new
  end

  def other_alerts?(preference)
    preference.frequent_error_enabled? || preference.milestone_alerts_enabled? ||
      preference.monitor_alerts_enabled? || preference.project_spike_enabled? ||
      preference.performance_alerts_enabled? || preference.mobile_health_notifications_enabled? ||
      preference.release_notifications_enabled? || preference.workflow_mode != "off"
  end

  # Words.

  def count_in_words(number)
    ActiveSupport::NumberHelper.number_to_delimited(number)
  end

  def days_in_words(days)
    "#{count_in_words(days)} #{'day'.pluralize(days)}"
  end

  def time_ago(time)
    "#{ApplicationController.helpers.distance_of_time_in_words(time, now)} ago"
  end

  def period_in_words(seconds)
    { 1 => "a second", 60 => "a minute", 3_600 => "an hour", 86_400 => "a day" }.fetch(seconds) do
      "every #{count_in_words(seconds)} seconds"
    end
  end
end
