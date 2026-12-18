# frozen_string_literal: true

module Logister
  class TelemetryLedgerCleanup
    DEFAULT_BATCH_SIZE = 500
    # Outbox ids one backlog statement reads. Measured at about 7,400 ids a
    # second on a busy shared volume, 50,000 ids take about 7 seconds.
    DEFAULT_BACKLOG_SCAN_IDS = 50_000
    MAX_BACKLOG_SCAN_IDS = 1_000_000
    BACKLOG_STATEMENT_TIMEOUT = "30s"

    def self.call(expired_before: Time.current, batch_size: DEFAULT_BATCH_SIZE, watermarks_before: nil)
      new(
        expired_before: expired_before,
        batch_size: batch_size,
        watermarks_before: watermarks_before || expired_before - TelemetryProjectionWatermark::RETENTION
      ).call
    end

    # Once retention deletes a source, its outbox row and deliveries have no
    # further use: delivery repair and replay both need the source, and a
    # retried request is answered from the idempotency key's acceptance
    # metadata. The key itself stays until its 120-day expiry. Deleting the
    # outbox row cascades to its deliveries. The caller must hold the key,
    # outbox, and delivery row locks, in that order.
    def self.prune_retired_outbox!(key_ids)
      key_ids = Array(key_ids).compact
      return 0 if key_ids.empty?

      TelemetryOutboxEvent.where(telemetry_idempotency_key_id: key_ids)
                          .where(retired_key_predicate)
                          .where(replay_requirement.arel.exists.not)
                          .delete_all
    end

    # Sweep for outbox rows whose source was retired before retention began
    # pruning them inline. Most outbox rows are not retired, and finding the
    # few that are means reading every row in between. So each statement
    # covers at most scan_ids outbox ids, as well as at most batch_size rows,
    # and runs under BACKLOG_STATEMENT_TIMEOUT.
    #
    # The sweep runs from after_id to through_id, which defaults to the
    # highest outbox id when it starts. It stops at limit retired rows, after
    # max_ids ids, when continue_if (called before each statement) returns
    # false, or when a statement times out (stopped_by: "statement_timeout").
    # next_after_id is the end of the last range it finished, even a range
    # with no retired rows, so pass it as after_id to continue. exhausted is
    # true only once next_after_id reaches through_id.
    def self.prune_retired_backlog(limit:, after_id: 0, through_id: nil, batch_size: DEFAULT_BATCH_SIZE,
                                   scan_ids: DEFAULT_BACKLOG_SCAN_IDS, max_ids: nil, dry_run: true, continue_if: nil)
      limit = Integer(limit)
      batch_size = batch_size.to_i.clamp(1, 5_000)
      scan_ids = Integer(scan_ids).clamp(1, MAX_BACKLOG_SCAN_IDS)
      cursor = Integer(after_id.presence || 0)
      through_id = through_id.nil? ? TelemetryOutboxEvent.maximum(:id).to_i : Integer(through_id)
      stop_id = max_ids.nil? ? through_id : [ through_id, cursor + Integer(max_ids) ].min
      scanned = 0
      pruned = 0
      statements = 0
      stopped_by = nil

      begin
        with_backlog_statement_timeout do
          while cursor < stop_id && scanned < limit
            break if continue_if && !continue_if.call

            range_end = [ cursor + scan_ids, stop_id ].min
            take = [ batch_size, limit - scanned ].min
            rows = TelemetryOutboxEvent.where(retired_key_predicate)
                                       .where(id: (cursor + 1)..range_end)
                                       .order(:id)
                                       .limit(take)
                                       .pluck(:id, :telemetry_idempotency_key_id)
            statements += 1
            pruned += prune_backlog_rows(rows, dry_run: dry_run) if rows.any?
            scanned += rows.size
            # A full batch may leave retired rows later in the range.
            cursor = rows.size == take ? rows.last.first : range_end
          end
        end
      rescue ActiveRecord::QueryCanceled
        stopped_by = "statement_timeout"
      end

      {
        dry_run: dry_run,
        scanned_outbox_events: scanned,
        pruned_outbox_events: pruned,
        scan_statements: statements,
        next_after_id: cursor,
        through_id: through_id,
        exhausted: cursor >= through_id,
        stopped_by: stopped_by
      }.compact
    end

    def self.prune_backlog_rows(rows, dry_run:)
      outbox_ids = rows.map(&:first)
      return TelemetryOutboxEvent.where(id: outbox_ids).where(replay_requirement.arel.exists.not).count if dry_run

      prune_locked_backlog_batch(rows.map(&:last), outbox_ids)
    end
    private_class_method :prune_backlog_rows

    # Sets the timeout for this session and puts the previous value back, so
    # it also covers the row locks and deletes of each batch.
    def self.with_backlog_statement_timeout
      connection = TelemetryOutboxEvent.connection
      previous = connection.select_value("SHOW statement_timeout")
      connection.execute("SET statement_timeout = #{connection.quote(BACKLOG_STATEMENT_TIMEOUT)}")
      begin
        yield
      ensure
        connection.execute("SET statement_timeout = #{connection.quote(previous)}")
      end
    end
    private_class_method :with_backlog_statement_timeout

    def self.prune_locked_backlog_batch(key_ids, outbox_ids)
      TelemetryIdempotencyKey.transaction do
        TelemetryIdempotencyKey.where(id: key_ids).order(:id).lock.load
        TelemetryOutboxEvent.where(id: outbox_ids).order(:id).lock.load
        TelemetryDelivery.where(telemetry_outbox_event_id: outbox_ids).order(:id).lock.load
        prune_retired_outbox!(key_ids)
      end
    end
    private_class_method :prune_locked_backlog_batch

    def self.retired_key_predicate
      TelemetryIdempotencyKey.where(TelemetryIdempotencyKey.arel_table[:id].eq(TelemetryOutboxEvent.arel_table[:telemetry_idempotency_key_id]))
                             .source_retired
                             .arel.exists
    end
    private_class_method :retired_key_predicate

    def self.replay_requirement
      TelemetryDelivery.where(TelemetryDelivery.arel_table[:telemetry_outbox_event_id].eq(TelemetryOutboxEvent.arel_table[:id]))
                       .required_for_replay
    end
    private_class_method :replay_requirement

    def initialize(expired_before:, batch_size:, watermarks_before:)
      @expired_before = expired_before
      @batch_size = batch_size.to_i.clamp(1, 5_000)
      @watermarks_before = watermarks_before
    end

    def call
      deleted = 0
      loop do
        ids = cleanup_candidates.limit(batch_size).pluck(:id)
        break if ids.empty?

        removed_this_batch = ids.count { |id| delete_if_complete(id) }
        deleted += removed_this_batch
        break if removed_this_batch.zero?
      end
      cleanup_watermarks
      TelemetryProjectionBatch.cleanup_completed!
      deleted
    end

    private

    attr_reader :expired_before, :batch_size, :watermarks_before

    def cleanup_watermarks
      TelemetryProjectionWatermark.where(bucket_start_at: ...watermarks_before)
        .find_in_batches(batch_size: batch_size) do |watermarks|
          watermarks.each { |watermark| delete_watermark_if_inactive(watermark) }
        end
    end

    def delete_watermark_if_inactive(watermark)
      watermark.with_lock do
        return if incomplete_delivery_for?(watermark)

        watermark.destroy!
      end
    rescue ActiveRecord::RecordNotFound
      nil
    end

    def incomplete_delivery_for?(watermark)
      TelemetryDelivery.incomplete
        .joins(:telemetry_outbox_event)
        .where(project_id: watermark.project_id, destination: watermark.destination)
        .where(
          telemetry_outbox_events: {
            signal: watermark.signal,
            recorded_at: watermark.bucket_start_at...(watermark.bucket_start_at + 1.hour)
          }
        )
        .exists?
    end

    def cleanup_candidates
      # Start from the bounded expiry candidates and use the unique outbox key
      # lookup. Evaluating replay-group membership over the entire completed
      # delivery history would amplify this new retention protection.
      needed_outbox = TelemetryOutboxEvent.joins(:telemetry_deliveries)
        .where(TelemetryOutboxEvent.arel_table[:telemetry_idempotency_key_id].eq(TelemetryIdempotencyKey.arel_table[:id]))
        .merge(TelemetryDelivery.required_for_replay)

      TelemetryIdempotencyKey.expired(expired_before)
        .where(needed_outbox.arel.exists.not)
        .order(:expires_at, :id)
    end

    def delete_if_complete(id)
      key = TelemetryIdempotencyKey.find_by(id: id)
      return false unless key

      key.with_lock do
        return false if key.telemetry_outbox_event&.telemetry_deliveries&.required_for_replay&.exists?

        key.destroy!
      end
      true
    end
  end
end
