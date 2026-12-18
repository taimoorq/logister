# frozen_string_literal: true

require "rails_helper"

RSpec.describe Logister::PostgresStorageReclamation do
  # Keeps the Redis-backed progress in memory for each example.
  let(:memory_state_class) do
    Class.new(Logister::PostgresStorageReclamation::State) do
      def initialize
        super
        @values = {}
      end

      private

      def read
        @values.dup
      end

      def write(values)
        @values.merge!(values)
      end
    end
  end
  let(:state) { memory_state_class.new }
  let(:in_window) { Time.zone.parse("2026-11-06 00:50:00 UTC") }

  def settings(**overrides)
    Logister::PostgresStorageReclamation::Settings.new(**overrides)
  end

  def candidate(month, total: 5.gigabytes, rewrite: 40.megabytes)
    {
      name: "public.ingest_events_partitioned_#{month.tr('-', '_')}",
      month: month,
      total_bytes: total,
      estimated_reclaimable_bytes: total - rewrite,
      estimated_rewrite_bytes: rewrite,
      recommended_action: "compact"
    }
  end

  def compacted(name)
    { name: name, month: name[-7..].tr("_", "-"), total_bytes: 5.gigabytes, total_bytes_after: 40.megabytes,
      reclaimed_bytes: 5.gigabytes - 40.megabytes, elapsed_seconds: 1.5, dry_run: false }
  end

  def reclaim(now: in_window, **options)
    described_class.call(now: now, state: state, batch_pause: 0, **options)
  end

  # A session outside the connection pool, which transactional examples pin
  # to a single shared connection.
  def separate_session
    config = ActiveRecord::Base.connection_db_config.configuration_hash
    PG.connect(
      { dbname: config[:database], host: config[:host], port: config[:port], user: config[:username],
        password: config[:password] }.compact
    )
  end

  describe "partition compaction" do
    let(:candidates) { [ candidate("2026-05", total: 3.gigabytes), candidate("2026-06", total: 6.gigabytes) ] }
    let(:partitioning) { instance_double(Logister::IngestEventsPartitioning, compaction_candidates: candidates) }
    let(:guard) do
      instance_double(
        Logister::PostgresStorageReclamation::Guard,
        retention_active?: false,
        retention_running?: false,
        wal_lsn: "0/1000000",
        wal_bytes_since: 0,
        retained_wal_bytes: nil,
        used_disk_bytes: 80.gigabytes
      )
    end

    before do
      allow(partitioning).to receive(:compact_partition) { |name, **| compacted(name) }
    end

    def run(**options)
      reclaim(guard: guard, partitioning: partitioning, settings: settings(ledger_rows_per_run: 0, **options))
    end

    it "compacts the partition with the most reclaimable space, one per night, with short timeouts" do
      result = run

      expect(result).to include(status: "completed", in_window: true)
      expect(result.dig(:compaction, :compacted).pluck(:name)).to eq([ "public.ingest_events_partitioned_2026_06" ])
      expect(partitioning).to have_received(:compact_partition).once.with(
        "public.ingest_events_partitioned_2026_06",
        now: in_window, dry_run: false, lock_timeout: "3s", statement_timeout: "600s"
      )
    end

    it "does nothing outside its window or when it is turned off" do
      outside = reclaim(now: Time.zone.parse("2026-11-06 12:00:00 UTC"), guard: guard, partitioning: partitioning,
                        settings: settings)
      disabled = reclaim(guard: guard, partitioning: partitioning, settings: settings(enabled: false))

      expect(outside).to include(status: "held", reason: "outside_window", in_window: false)
      expect(disabled).to include(status: "held", reason: "disabled")
      expect(partitioning).not_to have_received(:compact_partition)
    end

    it "skips a partition whose lock stays busy and compacts the next one" do
      allow(partitioning).to receive(:compact_partition)
        .with("public.ingest_events_partitioned_2026_06", any_args)
        .and_raise(ActiveRecord::LockWaitTimeout)

      result = run

      expect(result.dig(:compaction, :skipped)).to contain_exactly(
        hash_including(name: "public.ingest_events_partitioned_2026_06", reason: "lock_unavailable")
      )
      expect(result.dig(:compaction, :compacted).pluck(:name)).to eq([ "public.ingest_events_partitioned_2026_05" ])
    end

    it "holds compaction while any retention run is active, and the ledger sweep while one is running" do
      allow(guard).to receive_messages(retention_active?: true, retention_running?: true)

      result = reclaim(guard: guard, partitioning: partitioning, settings: settings)

      expect(result.fetch(:compaction)).to eq(status: "held", reason: "retention_active")
      expect(result.fetch(:ledger)).to eq(status: "held", reason: "retention_running")
      expect(partitioning).not_to have_received(:compact_partition)
    end

    it "refuses a partition whose rewrite would exceed the size limit" do
      candidates.replace([ candidate("2026-07", rewrite: 3.gigabytes) ])

      result = run(max_rewrite_bytes: 1.gigabyte)

      expect(result.dig(:compaction, :skipped)).to contain_exactly(
        hash_including(name: "public.ingest_events_partitioned_2026_07", reason: "rewrite_too_large")
      )
      expect(described_class.attention(result)).to contain_exactly(hash_including(reason: "rewrite_too_large"))
      expect(partitioning).not_to have_received(:compact_partition)
    end

    it "holds while a replication slot retains too much WAL" do
      allow(guard).to receive(:retained_wal_bytes).and_return(6.gigabytes)

      result = run(max_retained_wal_bytes: 4.gigabytes)

      expect(result.fetch(:compaction)).to include(status: "held", reason: "wal_retention_high",
                                                   retained_wal_bytes: 6.gigabytes)
      expect(described_class.attention(result)).to contain_exactly(hash_including(reason: "wal_retention_high"))
      expect(partitioning).not_to have_received(:compact_partition)
    end

    it "does not start a rewrite that would exceed the run's WAL budget" do
      allow(guard).to receive(:wal_bytes_since).and_return(3.gigabytes + 990.megabytes)

      result = run(wal_budget_bytes: 4.gigabytes)

      expect(result.dig(:compaction, :skipped).pluck(:reason)).to eq(%w[wal_budget wal_budget])
      expect(partitioning).not_to have_received(:compact_partition)
    end

    it "keeps the rewrite and a reserve under the configured disk limit" do
      tight = run(disk_limit_bytes: 81.gigabytes)
      allow(guard).to receive(:used_disk_bytes).and_return(nil)
      unknown = run(disk_limit_bytes: 90.gigabytes)
      allow(guard).to receive(:used_disk_bytes).and_return(80.gigabytes)
      roomy = run(disk_limit_bytes: 90.gigabytes)

      expect(tight.dig(:compaction, :skipped).pluck(:reason)).to eq(%w[disk_headroom disk_headroom])
      expect(unknown.dig(:compaction, :skipped).pluck(:reason)).to eq(%w[disk_usage_unknown disk_usage_unknown])
      expect(roomy.dig(:compaction, :compacted).size).to eq(1)
    end

    it "bounds the statement by the time left in the window and does not start too close to its end" do
      late = reclaim(now: Time.zone.parse("2026-11-06 01:35:00 UTC"), guard: guard, partitioning: partitioning,
                     settings: settings(ledger_rows_per_run: 0))
      closing = reclaim(now: Time.zone.parse("2026-11-06 01:40:00 UTC"), guard: guard, partitioning: partitioning,
                        settings: settings(ledger_rows_per_run: 0))

      expect(late.dig(:compaction, :compacted).size).to eq(1)
      expect(partitioning).to have_received(:compact_partition)
        .with(anything, hash_including(statement_timeout: a_string_matching(/\A4[67]\ds\z|\A480s\z/)))
      expect(closing.dig(:compaction, :skipped)).to contain_exactly(hash_including(reason: "window_closing"))
    end

    it "stops after a statement timeout and leaves that partition alone for a week" do
      allow(partitioning).to receive(:compact_partition).and_raise(ActiveRecord::QueryCanceled)

      first = run
      allow(partitioning).to receive(:compact_partition) { |name, **| compacted(name) }
      next_night = reclaim(now: in_window + 1.day, guard: guard, partitioning: partitioning,
                           settings: settings(ledger_rows_per_run: 0))

      expect(first.dig(:compaction, :skipped)).to contain_exactly(
        hash_including(name: "public.ingest_events_partitioned_2026_06", reason: "statement_timeout")
      )
      expect(state.compaction_timed_out_at("public.ingest_events_partitioned_2026_06")).to be_present
      expect(next_night.dig(:compaction, :skipped)).to contain_exactly(
        hash_including(name: "public.ingest_events_partitioned_2026_06", reason: "recent_timeout")
      )
      expect(next_night.dig(:compaction, :compacted).pluck(:name)).to eq([ "public.ingest_events_partitioned_2026_05" ])
    end

    it "plans without compacting in a dry run, even outside the window" do
      result = reclaim(now: Time.zone.parse("2026-11-06 12:00:00 UTC"), dry_run: true, guard: guard,
                       partitioning: partitioning, settings: settings(ledger_rows_per_run: 0))

      expect(result).to include(status: "completed", dry_run: true, in_window: false)
      expect(result.dig(:compaction, :compacted)).to contain_exactly(
        hash_including(name: "public.ingest_events_partitioned_2026_06", dry_run: true)
      )
      expect(partitioning).not_to have_received(:compact_partition)
    end

    it "does not overlap a run that already holds the reclamation lock" do
      other = separate_session
      other.exec_params("SELECT pg_advisory_lock(hashtext($1))", [ described_class::ADVISORY_LOCK_KEY ])

      result = run

      expect(result).to include(status: "held", reason: "already_running")
      expect(partitioning).not_to have_received(:compact_partition)
    ensure
      other&.close
    end
  end

  describe "retired ledger backlog" do
    let(:now) { in_window }
    let(:guard) { Logister::PostgresStorageReclamation::Guard.new }
    let(:partitioning) { instance_double(Logister::IngestEventsPartitioning, compaction_candidates: []) }

    def ledger(status:, retired: true)
      event = create(:ingest_event, :metric, occurred_at: now - 40.days)
      key = TelemetryIdempotencyKey.create!(
        project: event.project, client_identifier: event.uuid, signal: event.event_type, record_type: "IngestEvent",
        record_id: event.id, recorded_at: event.occurred_at, expires_at: now + 80.days
      )
      outbox = TelemetryOutboxEvent.create!(
        project: event.project, telemetry_idempotency_key: key, client_identifier: event.uuid,
        signal: event.event_type, record_type: "IngestEvent", record_id: event.id, recorded_at: event.occurred_at,
        accepted_at: event.occurred_at, metadata: { "record_identifier" => event.uuid }
      )
      delivery = outbox.ensure_delivery!("clickhouse_event")
      delivery.update!(status: status, available_at: now)
      key.update!(source_retired_at: now - 10.days) if retired
      outbox
    end

    def run(at: now, **options)
      reclaim(now: at, guard: guard, partitioning: partitioning, settings: settings(**options))
    end

    it "prunes the backlog in nightly slices from a saved cursor and rests after a full pass" do
      retired = Array.new(3) { ledger(status: :completed) }
      protected_outbox = ledger(status: :terminal_failed)
      live_outbox = ledger(status: :completed, retired: false)

      first = run(ledger_rows_per_run: 2)
      later_outbox = ledger(status: :completed)
      second = run(at: now + 1.day, ledger_rows_per_run: 2)
      third = run(at: now + 2.days, ledger_rows_per_run: 2)
      rested = run(at: now + 3.days, ledger_rows_per_run: 2)

      expect(first.fetch(:ledger)).to include(pruned_outbox_events: 2, pass_complete: false,
                                              through_id: live_outbox.id)
      expect(second.fetch(:ledger)).to include(pruned_outbox_events: 1, pass_complete: false)
      expect(third.fetch(:ledger)).to include(pruned_outbox_events: 0, pass_complete: true)
      expect(rested.fetch(:ledger)).to include(status: "held", reason: "pass_complete")
      expect(TelemetryOutboxEvent.where(id: retired.map(&:id))).to be_empty
      expect(TelemetryOutboxEvent.where(id: [ protected_outbox.id, live_outbox.id, later_outbox.id ]).count).to eq(3)

      next_pass = run(at: now + 2.days + described_class::LEDGER_PASS_INTERVAL + 1.minute, ledger_rows_per_run: 10)

      expect(next_pass.fetch(:ledger)).to include(pruned_outbox_events: 1, pass_complete: true,
                                                  through_id: later_outbox.id)
      expect(TelemetryOutboxEvent.exists?(later_outbox.id)).to be(false)
    end

    it "stops between batches once the run's WAL budget is spent and resumes there" do
      ledger(status: :completed)
      allow(guard).to receive(:wal_bytes_since).and_return(5.gigabytes)

      stopped = run(wal_budget_bytes: 4.gigabytes)

      expect(stopped.fetch(:ledger)).to include(scanned_outbox_events: 0, stopped_by: "wal_budget",
                                                pass_complete: false)
      expect(state.ledger_cursor).to have_attributes(after_id: 0, completed_at: nil)
      expect(TelemetryOutboxEvent.count).to eq(1)
    end

    it "stops when a retention run starts deleting" do
      ledger(status: :completed)
      create(:project_retention_run, status: "waiting", dry_run: false)
      allow(guard).to receive(:retention_running?).and_return(false, true)

      result = run

      expect(result.fetch(:compaction)).to eq(status: "held", reason: "retention_active")
      expect(result.fetch(:ledger)).to include(stopped_by: "retention_running", pruned_outbox_events: 0)
    end

    it "previews a bounded slice without deleting or saving progress" do
      outbox = ledger(status: :completed)
      state.save_ledger_cursor(after_id: outbox.id - 1, through_id: outbox.id)

      result = reclaim(now: now, dry_run: true, guard: guard, partitioning: partitioning, settings: settings)

      expect(result.fetch(:ledger)).to include(pruned_outbox_events: 1, pass_complete: true)
      expect(TelemetryOutboxEvent.count).to eq(1)
      expect(state.ledger_cursor).to have_attributes(after_id: outbox.id - 1, completed_at: nil)
    end

    it "reads at most two ranges in a preview, wherever the pass stands" do
      outbox = ledger(status: :completed)
      state.save_ledger_cursor(after_id: outbox.id - 30, through_id: outbox.id)

      result = reclaim(now: now, dry_run: true, guard: guard, partitioning: partitioning,
                       settings: settings(ledger_scan_ids: 10))

      expect(result.fetch(:ledger)).to include(scan_statements: 2, next_after_id: outbox.id - 10,
                                               pruned_outbox_events: 0, pass_complete: false)
    end

    it "passes the scan window on, and keeps the cursor of a range that timed out for the next run" do
      outbox = ledger(status: :completed)
      allow(Logister::TelemetryLedgerCleanup).to receive(:prune_retired_backlog).and_return(
        scanned_outbox_events: 0, pruned_outbox_events: 0, scan_statements: 3, next_after_id: outbox.id - 1,
        through_id: outbox.id, exhausted: false, stopped_by: "statement_timeout"
      )

      result = run(ledger_scan_ids: 25_000)

      expect(Logister::TelemetryLedgerCleanup).to have_received(:prune_retired_backlog)
        .with(hash_including(scan_ids: 25_000, max_ids: nil, after_id: 0, through_id: outbox.id))
      expect(result.fetch(:ledger)).to include(stopped_by: "statement_timeout", pass_complete: false)
      expect(described_class.attention(result)).to include(reason: "statement_timeout")
      expect(state.ledger_cursor).to have_attributes(after_id: outbox.id - 1, through_id: outbox.id,
                                                     completed_at: nil)
    end
  end

  describe "against real partitions" do
    # VACUUM cannot run inside the example transaction. These examples rewrite
    # empty partitions in place and write no rows.
    self.use_transactional_tests = false

    before do
      stub_const("Logister::IngestEventsPartitioning::RETIREMENT_MAX_HEAP_BYTES", -1)
      stub_const("Logister::IngestEventsPartitioning::COMPACTION_MIN_RECLAIMABLE_BYTES", 1)
    end

    def session_settings(connection)
      %w[lock_timeout statement_timeout].index_with { |name| connection.select_value("SHOW #{name}") }
    end

    def reclamation_lock_held?(connection)
      connection.select_value(<<~SQL.squish)
        SELECT EXISTS (
          SELECT 1 FROM pg_locks
          WHERE locktype = 'advisory'
            AND objid = hashtext(#{connection.quote(described_class::ADVISORY_LOCK_KEY)})::oid
        )
      SQL
    end

    it "compacts an expired partition, then releases its lock and timeouts" do
      connection = ActiveRecord::Base.connection
      before_settings = session_settings(connection)

      result = reclaim(settings: settings(ledger_rows_per_run: 0))

      compacted = result.dig(:compaction, :compacted)
      expect(compacted.size).to eq(1)
      expect(compacted.first.fetch(:name)).to match(/\Apublic\.ingest_events_partitioned_2026_0\d\z/)
      expect(compacted.first.fetch(:total_bytes_after)).to be_a(Integer)
      expect(result.fetch(:wal_bytes)).to be >= 0
      expect(session_settings(connection)).to eq(before_settings)
      expect(reclamation_lock_held?(connection)).to be(false)
    end

    it "skips a partition another session is reading instead of waiting for it" do
      stub_const("#{described_class}::COMPACTION_LOCK_TIMEOUT", "200ms")
      partitioning = Logister::IngestEventsPartitioning.new
      target = partitioning.compaction_candidates(now: in_window).max_by { |c| c.fetch(:estimated_reclaimable_bytes) }
      before_settings = session_settings(ActiveRecord::Base.connection)
      reader = separate_session
      reader.exec("BEGIN")
      reader.exec("LOCK TABLE #{target.fetch(:name)} IN ACCESS SHARE MODE")

      result = reclaim(settings: settings(ledger_rows_per_run: 0))

      expect(result.dig(:compaction, :skipped)).to include(
        hash_including(name: target.fetch(:name), reason: "lock_unavailable")
      )
      expect(result.dig(:compaction, :compacted).pluck(:name)).not_to include(target.fetch(:name))
      expect(session_settings(ActiveRecord::Base.connection)).to eq(before_settings)
    ensure
      reader&.exec("ROLLBACK")
      reader&.close
    end
  end
end
