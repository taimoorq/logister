# frozen_string_literal: true

# The words of the Storage & retention pages.
module ProjectDataHelper
  # The kinds of data someone chooses a period for. `kind` is what
  # ProjectRetentionEstimate calls it and `key` is its place in the address.
  RetentionKind = Data.define(:key, :kind, :attribute, :title, :plural, :detail, :question, :lead)

  RETENTION_KINDS = [
    RetentionKind.new(
      key: "events", kind: :events, attribute: :hot_retention_days, title: "Events", plural: "events",
      detail: "Logs, metrics, transactions and check-ins", question: "How long should events be kept?",
      lead: "Events are logs, metrics, transactions and check-ins. Errors and traces have their own settings."
    ),
    RetentionKind.new(
      key: "traces", kind: :traces, attribute: :trace_retention_days, title: "Traces", plural: "traces",
      detail: "Request traces and spans", question: "How long should traces be kept?",
      lead: "Traces show what one request did, step by step. Events and errors have their own settings."
    ),
    RetentionKind.new(
      key: "errors", kind: :closed_errors, attribute: :error_retention_days, title: "Closed errors", plural: "closed errors",
      detail: "Resolved, ignored or archived issues", question: "How long should closed errors be kept?",
      lead: "An issue is closed once it is resolved, ignored or archived. Its events leave with it."
    )
  ].freeze

  def self.retention_kind(key)
    RETENTION_KINDS.find { |kind| kind.key == key.to_s }
  end

  def retention_days_words(days)
    days.nil? ? "Forever" : pluralize(days, "day")
  end

  # "for 30 days", or "forever".
  def retention_period_words(days)
    days.nil? ? "forever" : "for #{pluralize(days, 'day')}"
  end

  # The choices for a kind: the usual periods, today's when it is another one,
  # and Forever where that is allowed.
  def retention_period_options(kind, current)
    days = (ProjectRetentionPolicy::RETENTION_DAY_OPTIONS + [ current ].compact).uniq.sort
    ProjectRetentionEstimate::FOREVER_KINDS.include?(kind.kind) ? [ nil, *days ] : days
  end

  # "Events are kept for 30 days and traces for 14 days, then archived and removed."
  def retention_sentence(overview)
    policy = overview.policy
    kept = if policy.hot_retention_days == policy.trace_retention_days
      "Events and traces are kept #{retention_period_words(policy.hot_retention_days)}"
    else
      "Events are kept #{retention_period_words(policy.hot_retention_days)} and traces #{retention_period_words(policy.trace_retention_days)}"
    end
    "#{kept}, then #{overview.archive_guard_enabled? ? 'archived and removed' : 'removed without a copy'}."
  end

  # The page's sentence of state, with the times of the last and next cleanup.
  def data_sentence(overview)
    ran = overview.last_cleanup_at ? safe_join([ "The last cleanup ran ", local_time_tag(overview.last_cleanup_at, format: :long), "." ]) : "No cleanup has run yet."
    safe_join([ retention_sentence(overview), " ", ran, " The next runs ", local_time_tag(overview.next_sweep_at, format: :long), "." ])
  end

  def data_health_pill(overview)
    label, tone = case overview.health_status
    when :healthy then [ "On track", :success ]
    when :not_archiving, :archive_not_required then [ "Not archived", :neutral ]
    when :archive_run_in_progress then [ "Cleaning up now", :neutral ]
    else [ "Needs a look", :warning ]
    end
    settings_pill(label, tone: tone)
  end

  # What needs a look, as [title, detail, tone], or nil when nothing does.
  def data_health_notice(overview)
    case overview.health_status
    when :archive_not_required
      [ "Nothing is archived right now", "The nightly cleanup writes an export only when both switches under “Before data is removed” are on. Until then it removes old data without a copy.", :warning ]
    when :archive_gap
      gaps = overview.coverage_rows.count(&:archive_gap?)
      [ "Some older data hasn’t been archived yet",
        "#{gaps == 1 ? 'One kind of data holds' : "#{gaps} kinds of data hold"} rows older than the latest archive. They stay where they are until an archive succeeds.", :warning ]
    when :archive_run_stale
      [ "The cleanup has stopped moving", "It hasn’t reported progress for a while. Logister resumes it by itself, and nothing is removed until it does.", :warning ]
    when :archive_run_retrying
      [ "The cleanup hit a problem and is trying again", "Data stays where it is until the archive succeeds. The last error is below.", :warning ]
    when :awaiting_cleanup
      count = overview.outstanding_cleanup_count
      [ "#{counted(count, 'archive')} #{count == 1 ? 'is' : 'are'} written, but the originals are still here", "The next cleanup removes them. Nothing is lost.", :info ]
    when :needs_attention
      if overview.last_retention_run&.status == "failed"
        message = overview.last_retention_run.last_error_message.to_s.squish.presence
        [ "The last cleanup failed", [ ("#{message.delete_suffix('.')}." if message), "Nothing was removed without an archive. The next cleanup tries again." ].compact.join(" "), :danger ]
      else
        [ "The last archive failed", "The data it covered stays until an archive succeeds. The next cleanup tries again.", :danger ]
      end
    end
  end

  # The cost of keeping a kind of data for the days an estimate was made for.
  def retention_cost_words(kind, estimate)
    days = retention_days_words(estimate.days).downcase
    copy = if estimate.archived_first?
      "They are archived first, so you can still find them in Explore › Archives."
    else
      "They are removed without a copy and can’t be brought back."
    end

    case estimate.change
    when :same
      [ "This is how long #{kind.plural} are kept now", "Pick another period to see what it changes." ]
    when :longer
      [ "Keeping #{kind.plural} #{retention_period_words(estimate.days)} removes nothing extra",
        "New data stays longer from now on. What was already removed doesn’t come back." ]
    else
      if estimate.count.zero?
        [ "Shortening to #{days} removes nothing at the next cleanup", "No #{kind.plural} are older than #{days} yet. From then on they are removed as they reach that age." ]
      else
        [ "Shortening to #{days} removes about #{retention_removed_words(estimate)} at the next cleanup",
          "#{kind.title} older than #{days} are removed. #{copy}" ]
      end
    end
  end

  def retention_removed_words(estimate)
    noun = { events: "event", trace_spans: "trace span", issues: "closed error" }.fetch(estimate.removes)
    "#{number_with_delimiter(estimate.count)} #{noun.pluralize(estimate.count)}"
  end

  # "Trace spans, 15,507 rows, 3.1 MB"
  def telemetry_archive_words(archive)
    "#{retention_archive_scope_label(archive.scope)}, #{counted(archive.rows, 'row')}, #{number_to_human_size(archive.bytes)}"
  end
end
