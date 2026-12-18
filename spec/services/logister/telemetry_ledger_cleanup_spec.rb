# frozen_string_literal: true

require "rails_helper"

RSpec.describe Logister::TelemetryLedgerCleanup, type: :model do
  let(:now) { Time.zone.parse("2026-08-08 16:30:00 UTC") }

  it "deletes only expired fully delivered ledgers and retains terminal failures" do
    completed_key, completed_delivery = ledger(status: :pending)
    expect(completed_delivery.claim!(now: now)).to be(true)
    completed_delivery.mark_completed!(lease_token: completed_delivery.lease_token, at: now)
    completed_key.update_column(:expires_at, now - 1.day)

    terminal_key, terminal_delivery = ledger(status: :pending)
    expect(terminal_delivery.claim!(now: now)).to be(true)
    terminal_delivery.mark_failed!(
      StandardError.new("poison"),
      lease_token: terminal_delivery.lease_token,
      terminal: true,
      at: now
    )
    terminal_key.update_column(:expires_at, now - 1.day)

    expect {
      expect(described_class.call(expired_before: now)).to eq(1)
    }.to change(TelemetryIdempotencyKey, :count).by(-1)
      .and change(TelemetryOutboxEvent, :count).by(-1)
      .and change(TelemetryDelivery, :count).by(-1)

    expect(TelemetryIdempotencyKey.exists?(completed_key.id)).to be(false)
    expect(TelemetryIdempotencyKey.exists?(terminal_key.id)).to be(true)
    expect(terminal_delivery.reload).to be_terminal_failed
  end

  it "bounds old complete and mismatched watermarks while retaining active delivery buckets" do
    old_bucket = now - TelemetryProjectionWatermark::RETENTION - 1.hour
    removable = TelemetryProjectionWatermark.create!(
      project: create(:project),
      signal: "log",
      destination: "clickhouse_event",
      bucket_start_at: old_bucket,
      complete_at: old_bucket,
      accepted_count: 0,
      delivered_count: 0
    )
    _key, active_delivery = ledger(status: :pending)
    active_watermark = TelemetryProjectionWatermark.find_by!(
      project: active_delivery.project,
      signal: "metric",
      destination: "clickhouse_event"
    )
    active_watermark.update!(bucket_start_at: old_bucket)
    active_delivery.telemetry_outbox_event.update!(recorded_at: old_bucket)

    described_class.call(
      expired_before: now,
      watermarks_before: now - TelemetryProjectionWatermark::RETENTION
    )

    expect(TelemetryProjectionWatermark.exists?(removable.id)).to be(false)
    expect(TelemetryProjectionWatermark.exists?(active_watermark.id)).to be(true)
  end

  it "prunes the retired outbox backlog in bounded, resumable batches" do
    retired = Array.new(3) do
      key, delivery = ledger(status: :completed)
      key.update!(source_retired_at: now)
      [ key, delivery ]
    end
    failed_key, failed_delivery = ledger(status: :terminal_failed)
    failed_key.update!(source_retired_at: now)
    _live_key, live_delivery = ledger(status: :completed)
    kept_outbox_ids = [ failed_delivery, live_delivery ].map(&:telemetry_outbox_event_id)
    retired_outbox_ids = retired.map { |_key, delivery| delivery.telemetry_outbox_event_id }

    preview = described_class.prune_retired_backlog(limit: 10, dry_run: true)
    first = described_class.prune_retired_backlog(limit: 2, batch_size: 1, dry_run: false)
    rest = described_class.prune_retired_backlog(limit: 10, after_id: first.fetch(:next_after_id), dry_run: false)

    expect(preview).to include(scanned_outbox_events: 4, pruned_outbox_events: 3)
    expect(TelemetryOutboxEvent.where(id: retired_outbox_ids)).to be_empty
    expect(first).to include(scanned_outbox_events: 2, pruned_outbox_events: 2)
    expect(rest).to include(pruned_outbox_events: 1)
    expect(TelemetryDelivery.where(id: retired.map(&:last).map(&:id))).to be_empty
    expect(TelemetryIdempotencyKey.where(id: retired.map(&:first).map(&:id)).count).to eq(3)
    expect(TelemetryOutboxEvent.where(id: kept_outbox_ids).count).to eq(2)
    expect(failed_delivery.reload).to be_terminal_failed
  end

  it "bounds the backlog sweep by an upper id and a caller's continue check" do
    first, second, third = Array.new(3) do
      key, delivery = ledger(status: :completed)
      key.update!(source_retired_at: now)
      delivery.telemetry_outbox_event_id
    end
    checks = 0

    capped = described_class.prune_retired_backlog(limit: 10, through_id: second, dry_run: false)
    stopped = described_class.prune_retired_backlog(
      limit: 10, after_id: capped.fetch(:next_after_id), dry_run: false, continue_if: -> { (checks += 1) < 1 }
    )
    rest = described_class.prune_retired_backlog(limit: 10, after_id: capped.fetch(:next_after_id), dry_run: false)

    expect(capped).to include(pruned_outbox_events: 2, next_after_id: second, exhausted: true)
    expect(stopped).to include(scanned_outbox_events: 0, next_after_id: second, exhausted: false)
    expect(rest).to include(pruned_outbox_events: 1, next_after_id: third, exhausted: true)
    expect(TelemetryOutboxEvent.where(id: [ first, second, third ])).to be_empty
  end

  describe "across a sparse outbox" do
    # Retired rows at both ends of a 40-id stretch of unretired outbox rows.
    let!(:head) { retired_outbox }
    let!(:unretired) { Array.new(2) { ledger(status: :completed).last.telemetry_outbox_event_id } }
    let!(:tail) do
      skip_outbox_ids(40)
      retired_outbox
    end
    let(:start) { head - 1 }

    def retired_outbox
      key, delivery = ledger(status: :completed)
      key.update!(source_retired_at: now)
      delivery.telemetry_outbox_event_id
    end

    def skip_outbox_ids(count)
      ActiveRecord::Base.connection.execute(<<~SQL.squish)
        SELECT setval(pg_get_serial_sequence('telemetry_outbox_events', 'id'),
                      (SELECT max(id) FROM telemetry_outbox_events) + #{Integer(count)})
      SQL
    end

    # The id range of each outbox statement the block runs, from its binds.
    def scanned_ranges
      ranges = []
      callback = lambda do |*, payload|
        match = payload[:sql].match(/"telemetry_outbox_events"\."id" BETWEEN \$(\d+) AND \$(\d+)/)
        next unless match

        binds = payload[:type_casted_binds]
        binds = binds.call if binds.respond_to?(:call)
        ranges << match.captures.map { |position| Integer(binds.fetch(Integer(position) - 1)) }
      end
      ActiveSupport::Notifications.subscribed(callback, "sql.active_record") { yield }
      ranges
    end

    it "crosses the gap in bounded statements, moving the cursor through ranges with no retired rows" do
      result = nil
      ranges = scanned_ranges do
        result = described_class.prune_retired_backlog(limit: 10, after_id: start, scan_ids: 10, dry_run: false)
      end

      expect(ranges.size).to be > 3
      expect(ranges.size).to eq(result.fetch(:scan_statements))
      expect(ranges.first.first).to eq(head)
      expect(ranges.last.last).to eq(tail)
      expect(ranges).to all(satisfy { |from, to| to - from < 10 })
      expect(ranges.each_cons(2)).to all(satisfy { |(_, to), (from, _)| from == to + 1 })
      expect(result).to include(pruned_outbox_events: 2, next_after_id: tail, through_id: tail, exhausted: true)
      expect(TelemetryOutboxEvent.where(id: [ head, tail ])).to be_empty
      expect(TelemetryOutboxEvent.where(id: unretired).count).to eq(2)
    end

    it "stops in the gap and reports a cursor past the ranges it read" do
      checks = 0

      stopped = described_class.prune_retired_backlog(
        limit: 10, after_id: start, scan_ids: 10, dry_run: false, continue_if: -> { (checks += 1) <= 2 }
      )
      capped = described_class.prune_retired_backlog(
        limit: 10, after_id: stopped.fetch(:next_after_id), scan_ids: 10, max_ids: 15, dry_run: false
      )
      rest = described_class.prune_retired_backlog(limit: 10, after_id: capped.fetch(:next_after_id), dry_run: false)

      expect(stopped).to include(scan_statements: 2, pruned_outbox_events: 1, next_after_id: start + 20,
                                 through_id: tail, exhausted: false)
      expect(capped).to include(scan_statements: 2, pruned_outbox_events: 0, next_after_id: start + 35,
                                exhausted: false)
      expect(rest).to include(pruned_outbox_events: 1, next_after_id: tail, exhausted: true)
    end

    it "is exhausted only once the cursor reaches through_id" do
      empty_range = described_class.prune_retired_backlog(
        limit: 10, after_id: head, through_id: tail - 1, scan_ids: 100, dry_run: true
      )
      short_of_end = described_class.prune_retired_backlog(
        limit: 10, after_id: head, scan_ids: 100, max_ids: tail - head - 1, dry_run: true
      )

      expect(empty_range).to include(scanned_outbox_events: 0, next_after_id: tail - 1, exhausted: true)
      expect(short_of_end).to include(scanned_outbox_events: 0, next_after_id: tail - 1, through_id: tail,
                                      exhausted: false)
    end

    it "runs its statements under a short statement timeout and restores the session's own" do
      connection = ActiveRecord::Base.connection
      before = connection.select_value("SHOW statement_timeout")
      during = []

      described_class.prune_retired_backlog(
        limit: 10, after_id: start, scan_ids: 10, dry_run: true,
        continue_if: -> { during << connection.select_value("SHOW statement_timeout") }
      )

      expect(during.uniq).to eq([ described_class::BACKLOG_STATEMENT_TIMEOUT ])
      expect(connection.select_value("SHOW statement_timeout")).to eq(before)
    end

    it "stops at a range that times out and resumes from the range before it" do
      allow(described_class).to receive(:prune_backlog_rows).and_wrap_original do |original, rows, **options|
        raise ActiveRecord::QueryCanceled, "canceling statement due to statement timeout" if rows.map(&:first).include?(tail)

        original.call(rows, **options)
      end
      before = ActiveRecord::Base.connection.select_value("SHOW statement_timeout")

      timed_out = described_class.prune_retired_backlog(limit: 10, after_id: start, scan_ids: 10, dry_run: false)

      expect(timed_out).to include(stopped_by: "statement_timeout", pruned_outbox_events: 1, exhausted: false)
      expect(timed_out.fetch(:next_after_id)).to be_between(tail - 10, tail - 1)
      expect(TelemetryOutboxEvent.exists?(tail)).to be(true)
      expect(ActiveRecord::Base.connection.select_value("SHOW statement_timeout")).to eq(before)

      allow(described_class).to receive(:prune_backlog_rows).and_call_original
      retried = described_class.prune_retired_backlog(
        limit: 10, after_id: timed_out.fetch(:next_after_id), scan_ids: 10, dry_run: false
      )

      expect(retried).to include(pruned_outbox_events: 1, next_after_id: tail, exhausted: true)
      expect(TelemetryOutboxEvent.exists?(tail)).to be(false)
    end
  end

  def ledger(status:)
    event = create(:ingest_event, :metric, occurred_at: now)
    key = TelemetryIdempotencyKey.create!(
      project: event.project,
      client_identifier: event.uuid,
      signal: event.event_type,
      record_type: "IngestEvent",
      record_id: event.id,
      recorded_at: event.occurred_at,
      expires_at: now + 1.day
    )
    outbox = TelemetryOutboxEvent.create!(
      project: event.project,
      telemetry_idempotency_key: key,
      client_identifier: event.uuid,
      signal: event.event_type,
      record_type: "IngestEvent",
      record_id: event.id,
      recorded_at: event.occurred_at,
      accepted_at: now,
      metadata: { "record_identifier" => event.uuid }
    )
    delivery = outbox.ensure_delivery!("clickhouse_event")
    delivery.update!(status: status, available_at: now)
    [ key, delivery ]
  end
end
