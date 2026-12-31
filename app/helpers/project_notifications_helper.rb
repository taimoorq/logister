# frozen_string_literal: true

# The words of the My notifications pages.
module ProjectNotificationsHelper
  # A page of typed fields that a row on My notifications opens. `fields` are
  # the columns it may change.
  Rule = Data.define(:key, :title, :lead, :fields, :mobile_only_fields)

  RULES = [
    Rule.new(
      key: "noisy-error", title: "Noisy error", mobile_only_fields: [],
      lead: "One error is noisy when it happens more often than this. You get one email for it.",
      fields: %i[frequent_error_threshold_count frequent_error_window_minutes]
    ),
    Rule.new(
      key: "error-spike", title: "Error spike", mobile_only_fields: [],
      lead: "A spike counts every error in the project together, not one error at a time.",
      fields: %i[project_spike_threshold_count project_spike_window_minutes]
    ),
    Rule.new(
      key: "slow-requests", title: "Slow requests", mobile_only_fields: [],
      lead: "You hear about it when the slowest 5% of requests take this long or longer.",
      fields: %i[performance_p95_threshold_ms]
    ),
    Rule.new(
      key: "matches", title: "Only when it matches",
      lead: "Emails about errors and assigned work are sent only for issues that match everything here. Leave a field empty to match all.",
      fields: %i[environment_filter severity_filter status_filter],
      mobile_only_fields: %i[mobile_source_filter mobile_diagnostic_kind_filter mobile_build_filter mobile_channel_filter mobile_artifact_state_filter late_arrival_policy]
    ),
    Rule.new(
      key: "summary", title: "Summary email", mobile_only_fields: [],
      lead: "One email that sums up what happened, instead of or beside the ones sent at once.",
      fields: %i[digest_frequency digest_send_hour time_zone]
    ),
    Rule.new(
      key: "quiet-hours", title: "Quiet hours", mobile_only_fields: [],
      lead: "Emails that would go out at once are not sent during these hours, and not later either. The summary still covers them.",
      fields: %i[quiet_hours_start quiet_hours_end time_zone]
    ),
    Rule.new(
      key: "limit", title: "At most", mobile_only_fields: [],
      lead: "Caps the emails that go out at once. Each kind of alert is counted by itself, and the summary doesn’t count.",
      fields: %i[immediate_email_limit_per_hour]
    )
  ].freeze

  # The switches and the list choice that save at once, with the id of their row.
  # The ids other pages link to are the old ones.
  SAVE_AT_ONCE = {
    "first_occurrence_enabled" => "new_error",
    "regression_enabled" => "reopened_error",
    "milestone_alerts_enabled" => "milestones",
    "frequent_error_enabled" => "noisy_error",
    "project_spike_enabled" => "error_spike",
    "performance_alerts_enabled" => "performance-alerts",
    "mobile_health_notifications_enabled" => "mobile_health",
    "monitor_alerts_enabled" => "monitor-alerts",
    "workflow_mode" => "assigned_work",
    "quiet_hours_enabled" => "quiet_hours",
    "release_notifications_enabled" => "deployments",
    "usage_notifications_enabled" => "intake",
    "retention_notifications_enabled" => "cleanup"
  }.freeze

  WORKFLOW_OPTIONS = [ [ "Nothing", "off" ], [ "Issues assigned to me", "assigned_to_me" ], [ "Every issue", "all_project" ] ].freeze
  DIGEST_OPTIONS = [ [ "Off", "none" ], [ "Every day", "daily" ], [ "Every week, on Monday", "weekly" ] ].freeze
  STATUS_OPTIONS = [ [ "Unresolved", "unresolved" ], [ "Closed", "closed" ], [ "Any status", "all" ] ].freeze
  LATE_OPTIONS = [ [ "Send anyway", "notify_on_receipt" ], [ "Skip the email", "exact_time_only" ] ].freeze

  # What to call each mobile detail someone can match on, with an example.
  MOBILE_FILTERS = {
    mobile_build_filter: [ "Build", "Any build", "The build number the event carries, such as 412." ],
    mobile_channel_filter: [ "Channel", "Any channel", "Such as production, internal or TestFlight." ],
    mobile_diagnostic_kind_filter: [ "Diagnostic kind", "Any kind", "Such as crash, hang, anr or watchdog_termination." ],
    mobile_source_filter: [ "Evidence source", "Any source", "Such as sdk, metrickit or application_exit_info." ],
    mobile_artifact_state_filter: [ "Mapping or symbols", "Any state", "Whether the build’s mapping file or symbols were found." ]
  }.freeze

  def self.rule(key)
    RULES.find { |rule| rule.key == key.to_s }
  end

  def mobile_project?(project)
    project.integration_android? || project.integration_ios?
  end

  # "Email goes to … You hear at once about …, get a summary …, and nothing between …"
  def notification_sentence(preference)
    parts = [ notification_topics_words(preference), notification_summary_part(preference) ].compact
    return "Every email about #{preference.project.name} is off for you. Turn on what you want to hear about." if parts.empty?

    quiet = "nothing at once between #{hour_words(preference.quiet_hours_start)} and #{hour_words(preference.quiet_hours_end)}" if quiet_hours_apply?(preference)
    "Email goes to #{preference.user.email}. You #{[ *parts, quiet ].compact.to_sentence}."
  end

  # What is sent at once, in one breath; nil when nothing is.
  def notification_topics_words(preference)
    return if preference.immediate_email_limit_per_hour.zero?

    errors = [ ("new" if preference.first_occurrence_enabled?), ("reopened" if preference.regression_enabled?), ("noisy" if preference.frequent_error_enabled?) ].compact
    topics = [
      ("#{errors.to_sentence} errors" if errors.any?),
      ("milestones" if preference.milestone_alerts_enabled?),
      { "assigned_to_me" => "issues assigned to you", "all_project" => "changes to every issue" }[preference.workflow_mode],
      ("the project’s health" if preference.project_spike_enabled? || preference.performance_alerts_enabled? || preference.monitor_alerts_enabled? || preference.mobile_health_notifications_enabled?),
      ("its operations" if preference.release_notifications_enabled? || preference.usage_notifications_enabled? || preference.retention_notifications_enabled?)
    ].compact
    "hear at once about #{topics.to_sentence}" if topics.any?
  end

  def notification_summary_part(preference)
    case preference.digest_frequency
    when "daily" then "get a summary every day at #{hour_words(preference.digest_send_hour)}"
    when "weekly" then "get a summary on Mondays at #{hour_words(preference.digest_send_hour)}"
    end
  end

  def quiet_hours_apply?(preference)
    preference.quiet_hours_enabled? && preference.quiet_hours_start != preference.quiet_hours_end && preference.immediate_email_limit_per_hour.positive?
  end

  # The current value of the row a rule opens from.
  def notification_rule_words(rule_key, preference)
    case rule_key
    when "noisy-error"
      "#{counted(preference.frequent_error_threshold_count, 'event')} or more in #{counted(preference.frequent_error_window_minutes, 'minute')}"
    when "error-spike"
      "#{counted(preference.project_spike_threshold_count, 'error')} or more across the project in #{counted(preference.project_spike_window_minutes, 'minute')}"
    when "slow-requests"
      "95th percentile at #{number_with_delimiter(preference.performance_p95_threshold_ms)} ms or more"
    when "summary"
      { "none" => "Off", "daily" => "Every day · #{hour_words(preference.digest_send_hour)}", "weekly" => "Mondays · #{hour_words(preference.digest_send_hour)}" }.fetch(preference.digest_frequency)
    when "quiet-hours"
      if preference.quiet_hours_start == preference.quiet_hours_end
        "Starts and ends at #{hour_words(preference.quiet_hours_start)}, so no hour is quiet"
      else
        "#{hour_words(preference.quiet_hours_start)} to #{hour_words(preference.quiet_hours_end)}, #{time_zone_words(preference.time_zone)}"
      end
    when "limit"
      preference.immediate_email_limit_per_hour.zero? ? "None are sent at once" : "#{counted(preference.immediate_email_limit_per_hour, 'email')} an hour for each kind"
    when "matches"
      notification_match_words(preference)
    end
  end

  # "production · error · unresolved", or "Every issue".
  def notification_match_words(preference)
    values = [ preference.environment_filter, preference.severity_filter ].map { |value| value unless value == ProjectNotificationPreference::FILTER_ALL }
    values << preference.status_filter unless preference.status_filter == "all"
    if mobile_project?(preference.project)
      mobile = MOBILE_FILTERS.keys.count { |field| preference.public_send(field) != ProjectNotificationPreference::FILTER_ALL }
      values << counted(mobile, "mobile detail") if mobile.positive?
      values << "no late events" if preference.late_arrival_policy == "exact_time_only"
    end
    values.compact.join(" · ").presence || "Every issue"
  end

  def hour_words(hour)
    format("%02d:00", hour)
  end

  def hour_options
    (0..23).map { |hour| [ hour_words(hour), hour ] }
  end

  def time_zone_words(name)
    name == "UTC" ? "UTC" : "#{name.tr('_', ' ').split('/').last} time"
  end

  # A filter as its field shows it: empty when it matches everything.
  def notification_filter_value(preference, field)
    value = preference.public_send(field)
    value unless value == ProjectNotificationPreference::FILTER_ALL
  end
end
