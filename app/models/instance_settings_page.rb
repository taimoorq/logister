# frozen_string_literal: true

# One page of instance settings as it is read: the sentence it opens with, its
# state, which settings sit in which group, and what changed recently. It
# returns words and settings, no markup, and never a secret.
class InstanceSettingsPage
  Group = Data.define(:key, :title, :note, :setting_keys) do
    def initialize(key:, title:, setting_keys:, note: nil)
      super
    end
  end

  Change = Data.define(:title, :actor, :at)

  RESTART_NOTE = "A change here applies after the web and worker processes restart."

  # Where each setting sits. Rarely changed ones go under Advanced.
  LAYOUTS = {
    instance: {
      groups: [
        Group.new(key: :addresses, title: "Addresses", setting_keys: %w[general.public_url general.docs_url]),
        Group.new(key: :api_keys, title: "Project API keys", setting_keys: %w[general.api_key_prefix])
      ]
    },
    jobs: {
      groups: [
        Group.new(key: :redis, title: "Redis", setting_keys: %w[background_jobs.redis_url]),
        Group.new(key: :workers, title: "Workers", setting_keys: %w[background_jobs.sidekiq_concurrency], note: RESTART_NOTE)
      ],
      advanced: %w[background_jobs.sidekiq_redis_url background_jobs.cache_redis_url background_jobs.rate_limit_redis_url],
      advanced_summary: "A separate Redis for the job queue, the cache and rate limits"
    },
    sign_up: {
      groups: [
        Group.new(key: :domains, title: "Email domains", setting_keys: %w[authentication.registration_allowed_domains]),
        Group.new(key: :bot_check, title: "Bot check",
                  setting_keys: %w[authentication.turnstile_enabled authentication.turnstile_site_key authentication.turnstile_secret_key],
                  note: "A change to the bot check applies after the web processes restart.")
      ]
    },
    email: {
      groups: [
        Group.new(key: :server, title: "Server", setting_keys: %w[email.ses_region email.smtp_address email.smtp_port general.email_from]),
        Group.new(key: :sign_in, title: "Sign-in", setting_keys: %w[email.smtp_username email.smtp_password email.starttls])
      ],
      advanced: %w[email.smtp_domain email.open_timeout email.read_timeout email.configuration_set],
      advanced_summary: "Timeouts, the name Logister gives the server, and the SES configuration set"
    },
    analytics: {
      groups: [
        Group.new(key: :connection, title: "Connection", setting_keys: %w[clickhouse.url clickhouse.database clickhouse.username clickhouse.password])
      ],
      advanced: %w[
        clickhouse.events_table clickhouse.spans_table clickhouse.migration_username clickhouse.migration_password
        clickhouse.failure_throttle_seconds clickhouse.circuit_failure_threshold clickhouse.circuit_open_seconds
      ],
      advanced_summary: "Table names, a separate account for table changes, and what happens when ClickHouse is down"
    },
    archive_storage: {
      groups: [
        Group.new(key: :service, title: "Where", setting_keys: %w[archive_storage.service]),
        Group.new(key: :bucket, title: "S3 bucket",
                  setting_keys: %w[archive_storage.bucket archive_storage.region archive_storage.access_key_id archive_storage.secret_access_key],
                  note: "Archives that already exist stay where they were written.")
      ],
      advanced: %w[archive_storage.endpoint archive_storage.force_path_style archive_storage.prefix],
      advanced_summary: "S3-compatible storage and the folder in the bucket"
    },
    rate_limits: {
      groups: [
        Group.new(key: :defaults, title: "For every project",
                  setting_keys: %w[
                    authentication.public_api_rate_limit_requests authentication.public_api_auth_failure_rate_limit_requests
                    authentication.public_api_pre_auth_rate_limit_requests authentication.public_api_rate_limit_period_seconds
                  ],
                  note: "A project’s own limit replaces the first two for that project’s keys only.")
      ]
    },
    github: {
      groups: [
        Group.new(key: :app, title: "The App", setting_keys: %w[github.app_id github.app_slug github.private_key github.webhook_secret])
      ],
      advanced: %w[github.install_url github.web_url github.api_url github.api_version github.stateless_s2s_token],
      advanced_summary: "GitHub Enterprise Server addresses, the install address and the API version"
    },
    site: {
      groups: [
        Group.new(key: :analytics, title: "Visitor analytics", setting_keys: %w[public_site.google_tag_id public_site.cloudflare_analytics_token]),
        Group.new(key: :cookies, title: "Cookie banner",
                  setting_keys: %w[public_site.cookie_consent_enabled public_site.cookie_banner_id public_site.cookie_banner_base_url public_site.cookie_banner_position])
      ],
      advanced: %w[
        public_site.analytics_enabled public_site.analytics_cookie_category public_site.cookie_banner_script_url
        public_site.cookie_banner_proxy_enabled
      ],
      advanced_summary: "Analytics outside production, the consent category and how the banner loads"
    },
    monitoring: {
      groups: [
        Group.new(key: :destination, title: "Self-monitoring", setting_keys: %w[observability.api_key observability.endpoint]),
        Group.new(key: :updates, title: "Updates", setting_keys: %w[observability.update_checks_enabled observability.release_repository])
      ],
      advanced: %w[observability.github_token],
      advanced_summary: "A GitHub token, for releases in a private fork"
    }
  }.freeze

  # Settings a page places by hand instead of in one of its groups.
  PLACED_BY_HAND = %w[authentication.registration_mode clickhouse.mode].freeze

  CHANGE_WORDS = {
    "created" => "%s saved", "updated" => "%s changed", "removed" => "%s removed", "restored" => "%s put back"
  }.freeze
  EVENT_WORDS = {
    "test_passed" => "Check passed", "test_failed" => "Check failed", "skipped" => "Marked as not needed",
    "schema_repaired" => "Tables prepared", "schema_repair_failed" => "Preparing the tables failed",
    "connected" => "Project chosen for this Logister’s errors"
  }.freeze

  attr_reader :page, :overview

  delegate :key, :slug, :title, :setting_keys, to: :page

  def initialize(page, overview: InstanceSettingsOverview.new)
    @page = page.is_a?(InstanceConfiguration::Pages::Page) ? page : InstanceConfiguration::Pages.find!(page)
    @overview = overview
  end

  def row
    @row ||= overview.page(key)
  end

  def groups
    layout.fetch(:groups, [])
  end

  def advanced_keys
    layout.fetch(:advanced, [])
  end

  def advanced_summary
    layout[:advanced_summary]
  end

  def entry(setting_key)
    entries.fetch(setting_key)
  end

  def value(setting_key)
    entry(setting_key).effective_value
  end

  # "Using defaults", or how many of the advanced settings are not.
  def advanced_value
    set = advanced_keys.count { |setting_key| entry(setting_key).source != :default }
    set.zero? ? "Using defaults" : "#{set} set"
  end

  def locked_entries
    entries.values.select(&:environment_override?)
  end

  # --- The sentence a page opens with --------------------------------------

  def lead
    send("#{key}_lead")
  end

  def changes(limit:)
    recent_changes.limit(limit).map do |change|
      Change.new(title: change_title(change), actor: change.actor, at: change.created_at)
    end
  end

  def changes_count
    recent_changes.count
  end

  # What the latest check measured, when it passed on the settings in effect:
  # queue sizes and Redis policies, or ClickHouse tables and coverage.
  def check_details
    return {} unless key.in?(%i[jobs analytics]) && check&.passed? && check.current?

    step = Installation.current_if_available&.installation_steps&.find_by(key: page.check_section, status: "verified")
    step ? step.details : {}
  end

  # "email-smtp.us-east-1.amazonaws.com": the server email goes to, typed or worked out.
  def mail_server
    value("email.smtp_address").presence || "email-smtp.#{value('email.ses_region')}.amazonaws.com"
  end

  def mail_provider
    mail_server.end_with?(".amazonaws.com") ? "Amazon SES" : mail_server
  end

  private

  def layout
    LAYOUTS.fetch(key, {})
  end

  def entries
    @entries ||= page.entries.index_by(&:key)
  end

  def check
    row.check
  end

  def current_check
    check if check&.current?
  end

  def instance_lead
    return row.problem if row.problem

    "People open this Logister at #{row.value}."
  end

  def jobs_lead
    return "Redis and the workers haven’t been checked#{check ? ' since these settings changed' : ' yet'}." unless current_check
    return "The last check, #{checked_when}, found a problem. #{check.summary}" if check.failed?

    workers = check.facts["sidekiq_processes"].to_i
    running = workers.positive? ? " and #{counted(workers, 'worker')} #{workers == 1 ? 'was' : 'were'} running" : ""
    "Redis answered#{running} at the last check, #{checked_when}."
  end

  def sign_up_lead
    return row.problem if row.problem

    who = case value("authentication.registration_mode")
    when "closed" then "Nobody new can create an account"
    when "allowed_domains" then "Only people at #{either(allowed_domains)} can create an account"
    else "Anyone can create an account"
    end
    bot_check = value("authentication.turnstile_enabled") ? "new sign-ups pass a bot check first" : "there is no bot check"
    value("authentication.registration_mode") == "closed" ? "#{who}. People who have one can still sign in." : "#{who}, and #{bot_check}."
  end

  def email_lead
    return "Email isn’t set up, so confirmations, password resets, invitations and alerts are not sent." if row.state == :off
    return row.problem if row.problem

    sending = "Confirmations, invitations and alerts go out through #{mail_provider} as #{value('general.email_from')}."
    result = if !current_check
      check ? "The settings changed since the last test." : "They haven’t been tested yet."
    elsif check.passed?
      "The last test passed #{checked_when}."
    else
      "The last test failed #{checked_when}."
    end
    "#{sending} #{result}"
  end

  def analytics_lead
    move = overview.analytics_move
    return "Dashboards read from ClickHouse. PostgreSQL goes on storing events." if move.finished?
    return "Dashboards read from PostgreSQL. ClickHouse is connected but not used yet." if !move.started? && move.done_count.positive?
    return "Dashboards read from PostgreSQL, which is right for most installs. ClickHouse makes them faster when there are millions of events." unless move.started?

    history = move.steps.find { |step| step.key == :copy_history }.done ? "and has every event from the day that was checked" : "but earlier events aren’t all there yet"
    [ "Dashboards read from PostgreSQL. ClickHouse gets a copy of every new event #{history}.", row.problem ].compact.join(" ")
  end

  def archive_storage_lead
    return row.problem if row.problem

    where = value("archive_storage.service") == "s3" ? "Archives go to the S3 bucket #{value('archive_storage.bucket')}." : "Archives are kept on this server’s own disk."
    "#{where} #{checked_words('It')}"
  end

  def rate_limits_lead
    limit = InstanceConfiguration::ProjectRateLimitOverrides.limit_words(
      value("authentication.public_api_rate_limit_requests"), value("authentication.public_api_rate_limit_period_seconds")
    )
    own = InstanceConfiguration::ProjectRateLimitOverrides.count
    others = case own
    when 0 then "No project has its own limit."
    when 1 then "1 project has its own limit."
    else "#{delimited(own)} projects have their own limit."
    end
    "Each project key may send #{limit.sub(' ', ' requests ')}. #{others}"
  end

  def github_lead
    return "The GitHub App isn’t set up, so projects can’t show source code or open GitHub issues." if row.state == :off
    return row.problem if row.problem

    "Projects can show source code and open GitHub issues through the App. #{checked_words('It')}"
  end

  def site_lead
    analytics = [ ("Google Analytics" if value("public_site.google_tag_id").present?),
                  ("Cloudflare Web Analytics" if value("public_site.cloudflare_analytics_token").present?) ].compact
    banner = value("public_site.cookie_consent_enabled") && value("public_site.cookie_banner_id").present?
    counted_by = analytics.any? ? "Public pages can load #{analytics.to_sentence} once a visitor agrees" : "Public pages load no visitor analytics"
    "#{counted_by}, and #{banner ? 'show a cookie banner' : 'no cookie banner is shown'}."
  end

  def monitoring_lead
    status = Logister::SelfMonitoringStatus.new
    reporting = if status.connected?
      "This Logister reports its own errors to the project #{status.project.name}."
    elsif row.problem
      "This Logister is meant to report its own errors to #{status.project.name}, but the connection isn’t complete."
    elsif value("observability.api_key").present?
      "This Logister reports its own errors to #{host_of(value('observability.endpoint')) || 'another address'}."
    else
      "This Logister doesn’t report its own errors anywhere."
    end
    "#{reporting} #{version_sentence}"
  end

  # --- Words ---------------------------------------------------------------

  def version_sentence
    version = overview.running_version || "a version without a number"
    return "You are on #{version}. Checks for new releases are off." unless value("observability.update_checks_enabled")

    update = overview.available_update
    update ? "You are on #{version}, and #{update.latest_version} is available." : "You are on #{version}. No newer release was found."
  end

  def checked_words(subject)
    return "#{subject} hasn’t been checked#{check ? ' since these settings changed' : ' yet'}." unless current_check

    "The last check #{check.passed? ? 'passed' : 'failed'} #{checked_when}."
  end

  def allowed_domains
    RegistrationPolicy.parse_domains(value("authentication.registration_allowed_domains"))
  end

  def either(names)
    names.to_sentence(two_words_connector: " or ", last_word_connector: " or ")
  end

  def host_of(url)
    URI.parse(url.to_s).host
  rescue URI::InvalidURIError
    nil
  end

  def counted(count, noun)
    "#{delimited(count)} #{count == 1 ? noun : noun.pluralize}"
  end

  def delimited(number)
    ActiveSupport::NumberHelper.number_to_delimited(number)
  end

  def checked_when
    InstanceConfiguration::Wording.when_words(check.checked_at)
  end

  # --- Recent changes ------------------------------------------------------

  def recent_changes
    keys = setting_keys.dup
    keys << "section.#{page.check_section}" if page.check_section
    keys << "observability.self_monitoring_project" if key == :monitoring
    InstanceSettingChange.where(key: keys).includes(:actor).order(created_at: :desc, id: :desc)
  end

  def change_title(change)
    pattern = CHANGE_WORDS[change.action]
    return EVENT_WORDS.fetch(change.action) { change.action.humanize } unless pattern && change.key.in?(setting_keys)

    format(pattern, InstanceConfiguration::Wording.title(change.key))
  end
end
