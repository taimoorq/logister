# frozen_string_literal: true

module Logister
  # Gives disk space back to PostgreSQL without an operator. Once a night,
  # inside a quiet window, one bounded pass:
  #
  # 1. compacts expired ingest_events partitions whose recommended action is
  #    "compact". VACUUM FULL rewrites only the few rows still referenced by
  #    error groups, occurrences or check-in monitors, and drops the rest of
  #    the file.
  # 2. deletes outbox and delivery rows of sources that retention already
  #    retired, continuing from where the previous night stopped.
  #
  # Each step checks its guards before it starts and between units of work,
  # and stops at the first limit it reaches. A second run does not queue: the
  # run lock is a try-lock. VACUUM FULL waits at most COMPACTION_LOCK_TIMEOUT
  # for its lock. Once it holds the lock, every query that reads the
  # partition waits for the rewrite, ingest's duplicate lookup included, so
  # Logister stops answering for as long as the rewrite runs. Ledger batches
  # take ordinary row locks, in the same order as retention. Each ledger
  # statement reads a bounded range of outbox ids under a short statement
  # timeout, so the guards are checked again every few seconds.
  class PostgresStorageReclamation
    EVENT_NAME = "postgres_storage_reclamation.logister"
    ADVISORY_LOCK_KEY = "logister:postgres_storage_reclamation"
    COMPACTION_LOCK_TIMEOUT = "3s"
    # Stop this long before the window closes, and do not start a rewrite
    # with less time left than MIN_COMPACTION_TIME.
    WINDOW_END_MARGIN = 2.minutes
    MIN_COMPACTION_TIME = 5.minutes
    # VACUUM FULL writes a new heap and TOAST table, rebuilds the indexes and
    # WAL-logs all of it, before the old files are removed at commit.
    REWRITE_DISK_FACTOR = 3
    REWRITE_WAL_FACTOR = 2
    DISK_RESERVE_BYTES = 1.gigabyte
    COMPACTION_TIMEOUT_COOLDOWN = 7.days
    # After a full pass over the outbox, look again a month later for rows
    # whose replay protection has since ended.
    LEDGER_PASS_INTERVAL = 30.days
    LEDGER_BATCH_PAUSE = 0.05
    # A preview reads at most this many ledger ranges, whatever time it runs.
    DRY_RUN_LEDGER_ROWS = 5_000
    DRY_RUN_LEDGER_STATEMENTS = 2
    ATTENTION_REASONS = %w[
      disk_headroom
      disk_usage_unknown
      recent_timeout
      rewrite_too_large
      statement_timeout
      wal_retention_high
    ].freeze

    def self.call(**options)
      new(**options).call
    end

    # Skips and holds an operator should look at, such as a partition too
    # large to rewrite automatically.
    def self.attention(result)
      result.values_at(:compaction, :ledger).compact.flat_map do |step|
        entries = Array(step[:skipped]).dup
        entries << step.slice(:status, :reason, :retained_wal_bytes) if step[:status] == "held"
        entries << { reason: step[:stopped_by] } if step[:stopped_by]
        entries
      end.select { |entry| ATTENTION_REASONS.include?(entry[:reason].to_s) }
    end

    def initialize(now: Time.current, dry_run: false, ignore_window: false, settings: Settings.from_env,
                   connection: ActiveRecord::Base.connection, guard: nil, state: nil, partitioning: nil,
                   batch_pause: LEDGER_BATCH_PAUSE)
      @now = now.utc
      @dry_run = dry_run
      @ignore_window = ignore_window
      @settings = settings
      @connection = connection
      @guard = guard || Guard.new(connection: connection)
      @state = state || State.new
      @partitioning = partitioning || IngestEventsPartitioning.new(connection: connection)
      @batch_pause = batch_pause
      @started_monotonic = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    end

    def call
      return finish(held("disabled")) unless settings.enabled?

      @window_range = settings.window.range_at(now)
      @window_range = now...(now + settings.window.duration) if window_range.nil? && (ignore_window || dry_run)
      return finish(held("outside_window")) unless window_range

      with_run_lock do
        @start_lsn = guard.wal_lsn
        compaction = compact_partitions
        ledger = prune_ledger_backlog
        finish(base_result.merge(status: "completed", compaction: compaction, ledger: ledger,
                                 wal_bytes: guard.wal_bytes_since(start_lsn)))
      end
    end

    private

    attr_reader :now, :dry_run, :ignore_window, :settings, :connection, :guard, :state, :partitioning,
                :batch_pause, :window_range, :start_lsn

    def compact_partitions
      return step_held("disabled") if settings.partitions_per_run.zero?
      return step_held("retention_active") if guard.retention_active?

      retained = guard.retained_wal_bytes
      return step_held("wal_retention_high", retained_wal_bytes: retained) if wal_retention_high?(retained)

      compacted = []
      skipped = []
      attempted = Set.new
      while compacted.size < settings.partitions_per_run
        candidate = next_compaction_candidate(attempted)
        break unless candidate

        attempted << candidate.fetch(:name)
        if (refusal = compaction_refusal(candidate))
          skipped << compaction_entry(candidate, reason: refusal)
          break if refusal == "window_closing"

          next
        end

        outcome = run_compaction(candidate)
        if outcome.key?(:reason)
          skipped << outcome
          break if outcome.fetch(:reason) == "statement_timeout"
        else
          compacted << outcome
        end
      end

      { status: "done", compacted: compacted, skipped: skipped }
    end

    # Retention may have started, or a partition been compacted, since the
    # last look, so candidates are read again before each one.
    def next_compaction_candidate(attempted)
      partitioning.compaction_candidates(now: now)
                  .reject { |candidate| attempted.include?(candidate.fetch(:name)) }
                  .max_by { |candidate| candidate.fetch(:estimated_reclaimable_bytes) }
    end

    def compaction_refusal(candidate)
      rewrite_bytes = candidate.fetch(:estimated_rewrite_bytes)
      timed_out_at = state.compaction_timed_out_at(candidate.fetch(:name))
      return "recent_timeout" if timed_out_at && timed_out_at > current_time - COMPACTION_TIMEOUT_COOLDOWN
      return "rewrite_too_large" if rewrite_bytes > settings.max_rewrite_bytes
      return "window_closing" if seconds_left < MIN_COMPACTION_TIME
      return "wal_budget" if wal_written + (rewrite_bytes * REWRITE_WAL_FACTOR) > settings.wal_budget_bytes

      disk_refusal(rewrite_bytes * REWRITE_DISK_FACTOR)
    end

    def run_compaction(candidate)
      name = candidate.fetch(:name)
      return compaction_entry(candidate, dry_run: true) if dry_run

      statement_seconds = [ settings.max_compaction_seconds, seconds_left.floor ].min
      result = partitioning.compact_partition(
        name,
        now: now,
        dry_run: false,
        lock_timeout: COMPACTION_LOCK_TIMEOUT,
        statement_timeout: "#{statement_seconds}s"
      )
      result.slice(:name, :month, :total_bytes, :total_bytes_after, :reclaimed_bytes, :elapsed_seconds)
    rescue ActiveRecord::LockWaitTimeout
      compaction_entry(candidate, reason: "lock_unavailable")
    rescue ActiveRecord::QueryCanceled
      state.record_compaction_timeout(name, at: current_time)
      compaction_entry(candidate, reason: "statement_timeout", statement_timeout_seconds: statement_seconds)
    rescue IngestEventsPartitioning::CutoverError
      compaction_entry(candidate, reason: "no_longer_expired")
    end

    def compaction_entry(candidate, **details)
      candidate.slice(:name, :month, :total_bytes, :estimated_reclaimable_bytes, :estimated_rewrite_bytes)
               .merge(details)
    end

    def prune_ledger_backlog
      return step_held("disabled") if settings.ledger_rows_per_run.zero?
      return step_held("retention_running") if guard.retention_running?

      cursor = state.ledger_cursor
      if !cursor.in_progress? && cursor.completed_at && cursor.completed_at > current_time - LEDGER_PASS_INTERVAL
        return step_held("pass_complete", next_pass_after: (cursor.completed_at + LEDGER_PASS_INTERVAL).iso8601)
      end

      if (refusal = disk_refusal([ settings.wal_budget_bytes - wal_written, 0 ].max))
        return step_held(refusal)
      end

      after_id, through_id = ledger_pass_bounds(cursor)
      stopped_by = nil
      batches = 0
      continue_if = lambda do
        sleep(batch_pause) if batches.positive? && batch_pause.positive?
        batches += 1
        stopped_by = ledger_stop_reason
        stopped_by.nil?
      end

      result = TelemetryLedgerCleanup.prune_retired_backlog(
        limit: dry_run ? [ settings.ledger_rows_per_run, DRY_RUN_LEDGER_ROWS ].min : settings.ledger_rows_per_run,
        after_id: after_id,
        through_id: through_id,
        scan_ids: settings.ledger_scan_ids,
        max_ids: dry_run ? settings.ledger_scan_ids * DRY_RUN_LEDGER_STATEMENTS : nil,
        dry_run: dry_run,
        continue_if: continue_if
      )
      save_ledger_progress(result, through_id) unless dry_run

      result.except(:dry_run).merge(
        status: "done",
        through_id: through_id,
        pass_complete: result.fetch(:exhausted),
        stopped_by: stopped_by || result[:stopped_by]
      ).compact
    end

    # A pass covers the outbox as it was when the pass began. Rows added
    # since then belong to sources retention prunes inline.
    def ledger_pass_bounds(cursor)
      return [ cursor.after_id.to_i, cursor.through_id ] if cursor.in_progress?

      [ 0, TelemetryOutboxEvent.maximum(:id).to_i ]
    end

    def save_ledger_progress(result, through_id)
      if result.fetch(:exhausted)
        state.save_ledger_cursor(after_id: through_id, through_id: through_id, completed_at: current_time)
      else
        state.save_ledger_cursor(after_id: result.fetch(:next_after_id), through_id: through_id)
      end
    end

    def ledger_stop_reason
      return "window_closing" if current_time >= deadline
      return "wal_budget" if wal_written >= settings.wal_budget_bytes
      return "wal_retention_high" if wal_retention_high?(guard.retained_wal_bytes)

      "retention_running" if guard.retention_running?
    end

    # Refuses work whose temporary files and WAL could push the volume past
    # the configured limit. Without a limit, only the rewrite-size and WAL
    # bounds apply.
    def disk_refusal(needed_bytes)
      return unless settings.disk_limit_bytes

      used = guard.used_disk_bytes
      return "disk_usage_unknown" unless used

      "disk_headroom" if used + needed_bytes + DISK_RESERVE_BYTES > settings.disk_limit_bytes
    end

    def wal_retention_high?(retained_bytes)
      retained_bytes.present? && retained_bytes > settings.max_retained_wal_bytes
    end

    def wal_written
      guard.wal_bytes_since(start_lsn)
    end

    def with_run_lock
      return yield if dry_run

      lock_key = "hashtext(#{connection.quote(ADVISORY_LOCK_KEY)})"
      return finish(held("already_running")) unless connection.select_value("SELECT pg_try_advisory_lock(#{lock_key})")

      begin
        yield
      ensure
        connection.select_value("SELECT pg_advisory_unlock(#{lock_key})")
      end
    end

    def deadline
      window_range.end - WINDOW_END_MARGIN
    end

    def seconds_left
      deadline - current_time
    end

    # The clock starts at the given time, so a run evaluated for a moment in
    # the window keeps a consistent deadline.
    def current_time
      now + (Process.clock_gettime(Process::CLOCK_MONOTONIC) - @started_monotonic)
    end

    def base_result
      {
        dry_run: dry_run,
        evaluated_at: now.iso8601,
        window: settings.window.to_s,
        in_window: settings.window.range_at(now).present?
      }
    end

    def held(reason)
      base_result.merge(status: "held", reason: reason)
    end

    def step_held(reason, **details)
      { status: "held", reason: reason }.merge(details)
    end

    def finish(result)
      ActiveSupport::Notifications.instrument(EVENT_NAME, result)
      result
    end
  end
end
