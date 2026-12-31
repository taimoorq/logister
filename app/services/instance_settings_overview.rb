# frozen_string_literal: true

require "uri"

# What the instance settings overview says: one sentence of state, at most one
# next step, and every page as a row with its value in words and a state.
#
# A service's state is judged from the settings in effect, whether saved or
# supplied by the environment, and from its last check. Setup progress plays no
# part, so a service configured only through environment variables reads as
# what it is: not checked until a check of those settings passes, then working.
#
# It returns data and no markup. It reads the database and the cached release
# check, and never connects to the services it describes.
class InstanceSettingsOverview
  STATE_LABELS = {
    working: "Working",
    not_checked: "Not checked",
    needs_a_look: "Needs a look",
    in_progress: "In progress",
    off: "Off"
  }.freeze

  # state is one of STATE_LABELS' keys, or nil for a page with nothing to test
  # whose settings are in order (Users, Sign-up & protection, API rate limits,
  # Public site, Self-monitoring & updates). problem says why a page needs a
  # look when its settings, and not a failed check, are the reason.
  Page = Data.define(:key, :slug, :group, :title, :value, :state, :state_label, :check, :problem)

  # rows, row and action_label are the names ProjectSettingsOverview uses for
  # the same things, so one overview screen can draw either area.
  Group = Data.define(:title, :pages) do
    alias_method :rows, :pages
  end

  NextStep = Data.define(:title, :reason, :button_label, :page, :slug) do
    alias_method :action_label, :button_label
  end

  # How each service is named inside a sentence, and what its check does.
  NOT_CHECKED_STEPS = {
    jobs: {
      title: "Check background jobs", subject: "Redis and the workers haven't", verb: "checked", owner: "their",
      check: "The check takes a few seconds and changes nothing."
    },
    email: {
      title: "Send a test email", subject: "Email hasn't", verb: "tested", owner: "its",
      check: "The test sends one email directly and one through the job queue."
    },
    analytics: {
      title: "Check the analytics store", subject: "ClickHouse hasn't", verb: "checked", owner: "its",
      check: "The check reads from ClickHouse and changes nothing."
    },
    archive_storage: {
      title: "Check archive storage", subject: "Archive storage hasn't", verb: "checked", owner: "its",
      check: "The check writes, reads and deletes one small file."
    },
    github: {
      title: "Check the GitHub App", subject: "The GitHub App hasn't", verb: "checked", owner: "its",
      check: "The check asks GitHub to accept the App's credentials and changes nothing."
    }
  }.freeze

  ESSENTIAL_PAGES = %i[instance jobs].freeze

  def initialize(
    checks: InstanceConfiguration::ServiceChecks.latest_by_service,
    release_update: -> { Logister::ReleaseUpdateChecker.call },
    version: nil
  )
    @checks = checks
    @release_update = release_update
    @version = version
    @entries = {}
  end

  def pages
    @pages ||= InstanceConfiguration::Pages.all.map { |page| build_page(page) }
  end

  def page(key)
    pages.find { |page| page.key == key.to_sym }
  end

  alias_method :rows, :pages
  alias_method :row, :page

  def groups
    pages.group_by(&:group).map { |title, group_pages| Group.new(title: title, pages: group_pages) }
  end

  # :needs_a_look while any page needs a look or waits for a check.
  def state
    pages.any? { |page| %i[needs_a_look not_checked].include?(page.state) } ? :needs_a_look : :working
  end

  def state_label
    STATE_LABELS.fetch(state)
  end

  def sentence
    [ running_sentence, health_sentence, other_problems_sentence, environment_sentence ].compact.join(" ")
  end

  # The one thing to do next, or nil when nothing needs doing.
  def next_step
    return @next_step if defined?(@next_step)

    @next_step = needs_a_look_step || not_checked_step || in_progress_step
  end

  # How many settings the deploy's environment controls.
  def environment_setting_count
    @environment_setting_count ||= InstanceConfiguration::Registry.definitions.count do |definition|
      entry(definition.key).environment_override?
    end
  end

  # "4.2.1", or nil when the build carries no version.
  def running_version
    version
  end

  # The newer release, when the daily check found one.
  def available_update
    @release_update.call
  end

  def analytics_move
    @analytics_move ||= InstanceConfiguration::AnalyticsMove.new(mode: value("clickhouse.mode"), check: @checks["clickhouse"])
  end

  private

  def build_page(page)
    summary = send("#{page.key}_summary")
    state = summary[:state]
    Page.new(
      key: page.key,
      slug: page.slug,
      group: page.group,
      title: page.title,
      value: summary.fetch(:value),
      state: state,
      state_label: summary[:state_label] || (state && STATE_LABELS.fetch(state)),
      check: page.check_section && @checks[page.check_section],
      problem: summary[:problem]
    )
  end

  # --- Each page's value and state -----------------------------------------

  def instance_summary
    host = public_host
    valid = host.present? && InstanceConfiguration::CandidateCheck.http_url?(value("general.docs_url"))
    return { value: host || "No public address", state: :working } if valid

    { value: host || "No public address", state: :needs_a_look, problem: "The public address or the documentation address isn't a web address." }
  end

  def jobs_summary
    check = @checks["background_jobs"]
    workers = check.facts["sidekiq_processes"] if check&.current?
    value = if workers.nil?
      "Redis and Sidekiq workers"
    elsif workers.to_i.zero?
      "Redis, no workers running"
    else
      "Redis and #{counted(workers.to_i, 'worker')}"
    end
    { value: value, state: checked_state("background_jobs") }
  end

  def users_summary
    parts = [ counted(User.count, "person", "people") ]
    waiting = User.where(confirmed_at: nil).count
    parts << "#{delimited(waiting)} awaiting confirmation" if waiting.positive?
    { value: parts.join(" · "), state: nil }
  end

  def sign_up_summary
    problem = sign_up_problem
    { value: "#{sign_up_words} · bot check #{bot_check_on? ? 'on' : 'off'}", state: problem && :needs_a_look, problem: problem }
  end

  def email_summary
    username = value("email.smtp_username").present?
    password = value("email.smtp_password").present?
    return { value: "Not set up", state: :off } unless username || password

    unless username && password
      missing = username ? "password" : "username"
      return { value: email_provider, state: :needs_a_look, problem: "Email has no #{missing}, so nothing can be sent." }
    end

    { value: email_provider, state: checked_state("email") }
  end

  def analytics_summary
    move = analytics_move
    return { value: "PostgreSQL only", state: :off } unless move.started?
    return { value: "ClickHouse", state: checked_state("clickhouse") } if move.finished?

    check = @checks["clickhouse"]
    if check&.current? && check.facts["healthy"] == false
      return { value: "Moving to ClickHouse", state: :needs_a_look, problem: "ClickHouse didn't answer the last check, so new events may not be reaching it." }
    end

    { value: "Moving to ClickHouse", state: :in_progress, state_label: "Step #{move.current_step.number} of #{move.total}" }
  end

  def archive_storage_summary
    return { value: "Local disk", state: checked_state("archive_storage") } unless value("archive_storage.service") == "s3"

    bucket = value("archive_storage.bucket").presence
    return { value: "S3 bucket #{bucket}", state: checked_state("archive_storage") } if bucket

    { value: "S3, no bucket chosen", state: :needs_a_look, problem: "Archive storage is set to S3 but no bucket is chosen." }
  end

  def rate_limits_summary
    requests = value("authentication.public_api_rate_limit_requests")
    { value: "#{delimited(requests)} #{period_words(value('authentication.public_api_rate_limit_period_seconds'))} per key", state: nil }
  end

  def github_summary
    app_id = Logister::GithubAppConfig.app_id.present?
    private_key = Logister::GithubAppConfig.private_key_pem.present?
    return { value: "Not set up", state: :off } unless app_id || private_key

    unless app_id && private_key
      missing = app_id ? "private key" : "App ID"
      return { value: "Partly set up", state: :needs_a_look, problem: "The GitHub App has no #{missing}." }
    end

    projects = ProjectGithubInstallation.distinct.count(:project_id)
    value = projects.zero? ? "Not used by a project yet" : "Used by #{counted(projects, 'project')}"
    { value: value, state: checked_state("github") }
  end

  def site_summary
    parts = [ "Docs" ]
    parts << "analytics" if value("public_site.google_tag_id").present? || value("public_site.cloudflare_analytics_token").present?
    parts << "cookie banner" if value("public_site.cookie_consent_enabled") && value("public_site.cookie_banner_id").present?
    { value: parts.to_sentence(last_word_connector: " and "), state: nil }
  end

  def monitoring_summary
    status = Logister::SelfMonitoringStatus.new
    reporting = if status.connected?
      "Reporting to #{status.project.name}"
    elsif value("observability.api_key").present?
      "Reporting to #{host_of(value('observability.endpoint')) || 'another address'}"
    else
      "Not reporting"
    end
    problem = status.issues.first if status.linked? && !status.connected?
    { value: "#{reporting} · #{updates_words}", state: problem && :needs_a_look, problem: problem }
  end

  # --- Words ---------------------------------------------------------------

  def sign_up_words
    case value("authentication.registration_mode")
    when "closed" then "Closed to new accounts"
    when "allowed_domains"
      domains = allowed_domains
      case domains.size
      when 0 then "Only certain email domains"
      when 1 then "Only #{domains.first}"
      else "Only #{delimited(domains.size)} email domains"
      end
    else "Open to anyone"
    end
  end

  def sign_up_problem
    if value("authentication.turnstile_enabled") && !bot_check_on?
      "The bot check is switched on but one of its keys is missing, so it isn't running."
    elsif value("authentication.registration_mode") == "allowed_domains" && allowed_domains.empty?
      "Sign-up is limited to certain email domains but none is listed, so nobody new can sign up."
    end
  end

  def allowed_domains
    RegistrationPolicy.parse_domains(value("authentication.registration_allowed_domains"))
  end

  def bot_check_on?
    value("authentication.turnstile_enabled") &&
      value("authentication.turnstile_site_key").present? &&
      value("authentication.turnstile_secret_key").present?
  end

  def email_provider
    address = value("email.smtp_address").to_s.strip
    address.blank? || address.end_with?(".amazonaws.com") ? "Amazon SES" : address
  end

  def period_words(seconds)
    case seconds.to_i
    when 1 then "a second"
    when 60 then "a minute"
    when 3600 then "an hour"
    else "every #{delimited(seconds)} seconds"
    end
  end

  def updates_words
    return "update checks off" unless value("observability.update_checks_enabled")

    update = @release_update.call
    update ? "#{update.latest_version} available" : "up to date"
  end

  # --- The sentence --------------------------------------------------------

  def running_sentence
    host = public_host || "This instance"
    version.present? ? "#{host} is running Logister #{version}." : "#{host} is running Logister."
  end

  def health_sentence
    "#{essentials_words} and #{email_words}."
  end

  def essentials_words
    states = ESSENTIAL_PAGES.map { |key| page(key).state }
    if states.include?(:needs_a_look)
      "The essentials need a look"
    elsif states.include?(:not_checked)
      "Background jobs haven't been checked"
    else
      "The essentials are working"
    end
  end

  def email_words
    case page(:email).state
    when :working then "email is sending"
    when :not_checked then "email hasn't been tested"
    when :needs_a_look then "email needs a look"
    else "email is off"
    end
  end

  def other_problems_sentence
    titles = pages.reject { |page| (ESSENTIAL_PAGES + [ :email ]).include?(page.key) }
      .select { |page| page.state == :needs_a_look }
      .map(&:title)
    return if titles.empty?

    "#{titles.to_sentence(last_word_connector: ' and ')} #{titles.one? ? 'needs' : 'need'} a look."
  end

  def environment_sentence
    count = environment_setting_count
    return if count.zero?

    "#{counted(count, 'setting')} #{count == 1 ? 'comes' : 'come'} from your deploy's environment."
  end

  # --- The next step -------------------------------------------------------

  def needs_a_look_step
    page = pages.find { |candidate| candidate.state == :needs_a_look }
    return unless page

    NextStep.new(
      title: "Look at #{sentence_name(page)}",
      reason: page.problem || failed_check_reason(page),
      button_label: "Open #{page.title}",
      page: page.key,
      slug: page.slug
    )
  end

  def failed_check_reason(page)
    check = page.check
    "The last #{page.key == :email ? 'test' : 'check'} failed #{InstanceConfiguration::Wording.when_words(check.checked_at)}. #{check.summary}".strip
  end

  def not_checked_step
    page = pages.find { |candidate| candidate.state == :not_checked }
    return unless page

    words = NOT_CHECKED_STEPS.fetch(page.key)
    since = page.check ? "since #{words.fetch(:owner)} settings changed" : "yet"
    NextStep.new(
      title: words.fetch(:title),
      reason: "#{words.fetch(:subject)} been #{words.fetch(:verb)} #{since}. #{words.fetch(:check)}",
      button_label: words.fetch(:title),
      page: page.key,
      slug: page.slug
    )
  end

  def in_progress_step
    page = pages.find { |candidate| candidate.state == :in_progress }
    return unless page

    step = analytics_move.current_step
    NextStep.new(
      title: "Continue the move to ClickHouse",
      reason: "#{page.state_label}: #{step.title.downcase_first}.",
      button_label: "Continue the move",
      page: page.key,
      slug: page.slug
    )
  end

  def sentence_name(page)
    {
      instance: "the instance address",
      jobs: "background jobs",
      sign_up: "sign-up and protection",
      email: "email",
      analytics: "the analytics store",
      archive_storage: "archive storage",
      github: "the GitHub App",
      monitoring: "self-monitoring"
    }.fetch(page.key) { page.title }
  end

  # --- Reading settings ----------------------------------------------------

  def checked_state(section)
    check = @checks[section]
    return :not_checked unless check&.current?

    check.passed? ? :working : :needs_a_look
  end

  def entry(key)
    @entries[key] ||= InstanceConfiguration.entry(key)
  end

  def value(key)
    entry(key).effective_value
  end

  def public_host
    host_of(value("general.public_url"))
  end

  def host_of(url)
    return unless InstanceConfiguration::CandidateCheck.http_url?(url)

    URI.parse(url.to_s.strip).host
  end

  def version
    @version ||= begin
      configured = ENV["LOGISTER_RELEASE"].to_s.strip.delete_prefix("v")
      configured.match?(/\A[0-9]+(\.[0-9A-Za-z-]+)+\z/) ? configured : Rails.root.join("VERSION").read.strip.delete_prefix("v").presence
    rescue Errno::ENOENT
      nil
    end
  end

  def counted(count, singular, plural = singular.pluralize)
    "#{delimited(count)} #{count == 1 ? singular : plural}"
  end

  def delimited(number)
    ActiveSupport::NumberHelper.number_to_delimited(number)
  end
end
