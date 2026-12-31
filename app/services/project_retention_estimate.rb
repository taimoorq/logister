# frozen_string_literal: true

# What the next cleanup would remove if one kind of data were kept for `days`,
# for the "Change retention" task ("Shortening to 14 days removes about 61,400
# events tonight").
#
# The count follows the scopes Logister::ProjectRetentionRunner deletes from,
# measured against the cutoff the next scheduled sweep will use. It is a
# BoundedRowCount: exact up to 100,000 rows, PostgreSQL's planner estimate
# above that, so it stays cheap on any table size. Rows held back because a
# delivery is unfinished or an archive has not been verified are still counted;
# the number says what becomes eligible, which is why screens say "about".
class ProjectRetentionEstimate
  KINDS = {
    events: { policy_attribute: :hot_retention_days, removes: :events },
    traces: { policy_attribute: :trace_retention_days, removes: :trace_spans },
    closed_errors: { policy_attribute: :error_retention_days, removes: :issues }
  }.freeze
  # Only closed errors may be kept forever, written as nil days.
  FOREVER_KINDS = %i[closed_errors].freeze
  DAY_RANGE = (ProjectRetentionPolicy::MIN_RETENTION_DAYS..ProjectRetentionPolicy::MAX_RETENTION_DAYS)

  attr_reader :project, :kind, :days, :now

  def initialize(project:, kind:, days:, policy: nil, now: Time.current, count_limit: BoundedRowCount::DEFAULT_LIMIT)
    @project = project
    @kind = normalized_kind(kind)
    @days = normalized_days(days)
    @policy = policy
    @now = now
    @count_limit = count_limit
  end

  # A BoundedRowCount::Result: `count`, `exact?` and `approximate?`.
  def removed
    @removed ||= forever? ? BoundedRowCount.exact(0) : BoundedRowCount.call(removal_scope, limit: @count_limit)
  end

  delegate :count, :exact?, :approximate?, to: :removed

  # What `count` counts: :events, :trace_spans or :issues. Removing a closed
  # issue removes its error events with it; those are not counted separately.
  def removes
    KINDS.fetch(kind).fetch(:removes)
  end

  # When the next scheduled cleanup starts (the daily sweep, in UTC).
  def next_cleanup_at
    @next_cleanup_at ||= ProjectRetentionSweepJob.next_sidekiq_recurring_run_at(now)
  end

  # Rows older than this are removed by the next cleanup. Nil when kept forever.
  def cutoff_at
    next_cleanup_at - days.days unless forever?
  end

  # How long this kind is kept today; nil means forever.
  def current_days
    policy.public_send(KINDS.fetch(kind).fetch(:policy_attribute))
  end

  def forever?
    days.nil?
  end

  # :shorter, :longer or :same, comparing `days` with what is saved today.
  def change
    return :same if days == current_days
    return :longer if forever?
    return :shorter if current_days.nil?

    days < current_days ? :shorter : :longer
  end

  def shorter?
    change == :shorter
  end

  # True when the cleanup exports rows to archive storage and deletes them
  # only after the export is verified, so they stay findable in Explore › Archives.
  def archived_first?
    policy.archive_enabled? && policy.archive_before_delete?
  end

  private

  def policy
    @policy ||= project.retention_policy || ProjectRetentionPolicy.new
  end

  def normalized_kind(value)
    key = value.to_s.to_sym
    return key if KINDS.key?(key)

    raise ArgumentError, "Unknown retention kind #{value.inspect}; expected one of #{KINDS.keys.join(', ')}"
  end

  def normalized_days(value)
    if value.blank?
      return nil if FOREVER_KINDS.include?(kind)

      raise ArgumentError, "#{kind} need a number of days"
    end

    number = Integer(value, exception: false)
    return number if number && DAY_RANGE.cover?(number)

    raise ArgumentError, "days must be a whole number from #{DAY_RANGE.min} to #{DAY_RANGE.max}"
  end

  def removal_scope
    case kind
    when :events then event_scope
    when :traces then project.trace_spans.where("started_at < ?", cutoff_at)
    when :closed_errors then closed_error_scope
    end
  end

  # Logs, metrics, transactions and check-ins. Error events belong to an issue
  # and leave with it.
  def event_scope
    project.ingest_events
           .where("occurred_at < ?", cutoff_at)
           .where(event_type: hot_event_types)
           .where(error_group_id: nil)
  end

  def hot_event_types
    Logister::ProjectRetentionRunner::HOT_EVENT_TYPES.map { |event_type| IngestEvent.event_types.fetch(event_type) }
  end

  def closed_error_scope
    project.error_groups
           .where.not(status: ErrorGroup.statuses.fetch("unresolved"))
           .where("last_seen_at < ?", cutoff_at)
  end
end
