# frozen_string_literal: true

require "aws-partitions"

# Markup for the instance settings pages: how one registry setting becomes a
# row, and the draft form its fields belong to.
module InstanceSettingsHelper
  DRAFT_FORM_ID = "instance_settings_draft"

  STATE_TONES = { working: :success, needs_a_look: :warning, not_checked: :neutral, in_progress: :neutral, off: :neutral }.freeze

  # Pages whose check is worth offering before their settings, with its button
  # and what it does. The rest offer a quieter one below them.
  CHECKS = {
    instance: [ "Check the addresses", "Makes sure both are web addresses Logister can use." ],
    jobs: [ "Check background jobs", "Asks Redis for an answer and counts the running workers. It takes a few seconds and changes nothing." ],
    archive_storage: [ "Check archive storage", "Writes, reads and deletes one small file." ],
    github: [ "Check the GitHub App", "Asks GitHub to accept the App ID and the private key. It changes nothing." ],
    sign_up: [ "Check these settings", "Looks for keys and domains that are missing. It changes nothing." ],
    rate_limits: [ "Check these limits", "Makes sure every limit can be used. It changes nothing." ],
    site: [ "Check these settings", "Looks for addresses and IDs that are missing. It changes nothing." ],
    monitoring: [ "Check these settings", "Looks for an address or a key that can’t be used. It sends no error." ]
  }.freeze
  CHECK_FIRST = %i[instance jobs archive_storage github].freeze

  def instance_row_id(key)
    "setting_#{key.to_s.tr('.', '_')}"
  end

  def instance_field_id(key)
    "#{instance_row_id(key)}_field"
  end

  # What a check measured as [label, words] pairs, nested values included:
  # ["Queues: projector", "size 0, age seconds 0"].
  def check_findings(details)
    details.to_h.flat_map do |key, value|
      label = key.to_s.humanize
      if value.is_a?(Hash) && value.values.any?(Hash)
        value.map { |name, inner| [ "#{label}: #{name.to_s.humanize(capitalize: false)}", finding_words(inner) ] }
      else
        [ [ label, finding_words(value) ] ]
      end
    end
  end

  def instance_state_pill(row)
    settings_pill(row.state_label, tone: STATE_TONES.fetch(row.state)) if row.state
  end

  # The draft form holds only its bar: a switch is a form of its own and can sit
  # between the fields, so the fields join the draft by its id instead. That is
  # also why it listens to the whole document for typing.
  def instance_draft_data(dirty:)
    settings_draft_data(dirty: dirty).tap do |data|
      data[:action] = "#{data[:action]} input@document->draft#changed change@document->draft#changed"
    end
  end

  # Data for a form that leaves a page with typed fields on it: what is typed is
  # settled first, before anything is sent (see draft_first_controller.js).
  def instance_draft_first_data(data = {})
    data.merge(controller: "draft-first", action: "submit->draft-first#check", draft_first_draft_outlet: "##{DRAFT_FORM_ID}")
  end

  # One setting as a row: a switch or a list that saves at once, or a row that
  # opens to a typed field.
  def instance_setting_row(page, form, key)
    entry = page.entry(key)
    return render("admin/settings_pages/typed_row", page: page, form: form, entry: entry) unless InstanceConfiguration::ImmediateChange.possible?(entry)

    words = InstanceConfiguration::Wording.for(key)
    row = instance_row_id(key)
    url = admin_immediate_change_path(page.slug, key: key)
    settings_row(words.title, sub: words.sub, id: row) do
      if entry.type == :boolean
        settings_switch(url: url, name: "value", checked: entry.effective_value, row: row)
      else
        settings_choice(url: url, name: "value", options: InstanceConfiguration::Wording.options(entry.definition), selected: entry.effective_value, row: row)
      end
    end
  end

  # The value a row shows. The three request limits read as "1,200 a minute".
  def instance_row_value(page, entry)
    case entry.key
    when "authentication.public_api_rate_limit_requests", "authentication.public_api_auth_failure_rate_limit_requests",
         "authentication.public_api_pre_auth_rate_limit_requests"
      InstanceConfiguration::ProjectRateLimitOverrides.limit_words(entry.effective_value, page.value("authentication.public_api_rate_limit_period_seconds"))
    when "email.smtp_address"
      page.mail_server
    else
      InstanceConfiguration::Wording.value(entry)
    end
  end

  def instance_value_is_code?(entry)
    return false if entry.effective_value.blank?

    entry.type == :url || entry.key.in?(%w[email.smtp_address archive_storage.bucket clickhouse.database authentication.turnstile_site_key])
  end

  # Choices for a list typed as part of the draft. A setting the environment
  # controls can also have nothing saved to fall back on.
  def instance_draft_options(entry)
    options = InstanceConfiguration::Wording.options(entry.definition)
    return options unless entry.environment_override? && options.none? { |_label, value| value == "" }

    [ [ "Nothing saved", "" ] ] + options
  end

  # The Amazon SES regions, by name, with the one in use even if it is unknown.
  def ses_region_options(current)
    regions = %w[aws aws-us-gov aws-cn].flat_map { |name| Aws::Partitions.partition(name).regions }
      .select { |region| region.services.include?("SES") }
      .map { |region| [ "#{region.description} · #{region.name}", region.name ] }
      .sort
    regions.unshift([ current, current ]) if current.present? && regions.none? { |_name, code| code == current }
    regions
  end

  # The two commands that copy the last week, up to the hour that just began.
  def clickhouse_backfill_commands
    from = 7.days.ago.utc.to_date.iso8601
    to = Time.current.utc.beginning_of_hour.iso8601
    { "Events" => "events", "Traces" => "spans" }.transform_values do |signal|
      "SOURCE_COMPLETE_FROM=#{from} CONFIRM=backfill bin/rails 'logister:clickhouse:#{signal}:backfill[#{from},#{to}]'"
    end
  end

  # Where a project's own limits are edited today.
  def project_rate_limit_page_path(project)
    settings_project_path(project, section: "admin")
  end

  # The address GitHub sends webhooks to, from the public address in effect.
  def github_webhook_address
    "#{InstanceConfiguration.value('general.public_url').to_s.chomp('/')}#{github_webhooks_path}"
  end

  # Why this Logister's errors do not reach the chosen project, and what to do.
  def self_monitoring_problem_words(status)
    names = status.environment_override_keys
    if names.any?
      return "Your deploy’s environment sets #{names.to_sentence(last_word_connector: ' and ')} to something else. " \
             "Change #{names.one? ? 'it' : 'them'} there, then restart the web and worker processes."
    end
    return "The saved key belongs to another project or was revoked. Choose the project again to get a new key." unless status.api_key_matches?

    "Errors are sent to another address than this Logister’s own. Choose the project again to correct it."
  end

  ANALYTICS_STEPS = {
    connect: [ "connect", "Connect", "The address and account of your ClickHouse." ],
    prepare: [ "prepare", "Prepare the tables", "Logister creates the tables it needs in ClickHouse." ],
    copy_new: [ "copy", "Start copying", "Every new event goes to PostgreSQL and ClickHouse." ],
    copy_history: [ "history", "View progress", "Copies what PostgreSQL already has, then compares the two." ],
    switch: [ "switch", "Review the switch", "The last step. It needs a restart." ]
  }.freeze

  # What each task says once it is done.
  ANALYTICS_STEPS_DONE = {
    connect: "ClickHouse answered the last check.",
    prepare: "The tables match what Logister needs.",
    copy_new: "New events go to PostgreSQL and ClickHouse.",
    copy_history: "ClickHouse has every event from the day that was checked."
  }.freeze

  ANALYTICS_STEPS_WAITING = {
    prepare: "After ClickHouse is connected.",
    copy_new: "After the tables are ready.",
    copy_history: "After new events are being copied.",
    switch: "After the history check passes."
  }.freeze

  def analytics_step_slug(key)
    ANALYTICS_STEPS.fetch(key).first
  end

  def analytics_step_button(step)
    ANALYTICS_STEPS.fetch(step.key).second
  end

  def analytics_step_words(step, done:, now:)
    if done
      ANALYTICS_STEPS_DONE.fetch(step.key)
    elsif now
      ANALYTICS_STEPS.fetch(step.key).third
    else
      ANALYTICS_STEPS_WAITING.fetch(step.key)
    end
  end

  def person_name(user)
    user_display_name(user) || "Someone who no longer has an account"
  end

  def finding_words(value)
    case value
    when Hash then value.map { |key, inner| "#{key.to_s.humanize(capitalize: false)} #{finding_words(inner)}" }.join(", ").presence || "none"
    when Array then value.map { |inner| finding_words(inner) }.join("; ").presence || "none"
    when true then "yes"
    when false then "no"
    when nil, "" then "none"
    else value.to_s
    end
  end
end
