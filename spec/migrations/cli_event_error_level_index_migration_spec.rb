# frozen_string_literal: true

require "rails_helper"
require Rails.root.join("db/migrate/20261218020000_add_cli_event_error_level_index")

RSpec.describe AddCliEventErrorLevelIndex do
  subject(:migration) { described_class.new }

  let(:parent) { described_class::PARENT_INDEX }
  let(:leaf_definition) do
    "USING btree (project_id, occurred_at DESC, uuid DESC) " \
      "WHERE (((level)::text = 'error'::text) OR ((level)::text = 'fatal'::text))"
  end
  let(:concurrent_limits) { [ "SET lock_timeout = '0'", "SET statement_timeout = '10min'" ] }
  let(:limits_reset) { [ "RESET lock_timeout", "RESET statement_timeout" ] }

  it "is already satisfied by the schema the app ships" do
    allow(migration).to receive(:execute).and_call_original

    leaves = migration.suppress_messages do
      migration.up
      migration.send(:partition_names)
    end

    expect(migration).not_to have_received(:execute).with(/CREATE INDEX|DROP INDEX|ATTACH PARTITION/)
    expect(leaves).not_to be_empty
    migration.suppress_messages do
      expect(migration.send(:attached_partition_indexes).length).to eq(leaves.length)
      expect(migration.send(:valid_index?, parent)).to be(true)
    end
  end

  it "indexes exactly the levels the CLI API counts as errors" do
    levels = described_class::DEFINITION.scan(/= '(\w+)'::text/).flatten

    expect(levels).to match_array(Api::V1::Cli::EventFiltering::EVENT_ERROR_LEVELS)
  end

  it "leaves alone a partition created after the parent index" do
    migration.suppress_messages do
      migration.execute(<<~SQL.squish)
        CREATE TABLE public.ingest_events_partitioned_2031_01
        PARTITION OF public.ingest_events
        FOR VALUES FROM ('2031-01-01') TO ('2031-02-01')
      SQL
    end
    allow(migration).to receive(:execute).and_call_original

    migration.suppress_messages do
      expect(migration.send(:partition_index_attached?, "ingest_events_partitioned_2031_01")).to be(true)
      migration.up
    end

    expect(migration).not_to have_received(:execute).with(/CREATE INDEX|DROP INDEX|ATTACH PARTITION/)
  end

  it "names each leaf index after its partition" do
    expect(migration.send(:child_index_name, "ingest_events_partitioned_2026_12"))
      .to eq("idx_ie_cli_error_level_2026_12")
    expect(migration.send(:child_index_name, "public.ingest_events_partitioned_default"))
      .to eq("idx_ie_cli_error_level_default")
  end

  it "preserves a compatible incomplete partitioned parent on retry" do
    allow(migration).to receive(:index_present?).with(parent).and_return(true)
    allow(migration).to receive(:index_definition_compatible?).and_return(true)

    expect(migration).not_to receive(:execute)

    migration.send(:ensure_partitioned_parent_index!)
  end

  it "fails safely instead of cascade-dropping an incompatible parent" do
    allow(migration).to receive(:index_present?).and_return(true)
    allow(migration).to receive(:index_definition_compatible?).and_return(false)

    expect(migration).not_to receive(:execute)
    expect do
      migration.send(:ensure_partitioned_parent_index!)
    end.to raise_error(ActiveRecord::MigrationError, /incompatible definition/)
  end

  it "rebuilds a leaf index that an interrupted concurrent build left invalid" do
    allow(migration).to receive(:index_present?).with("idx_ie_cli_error_level_2026_12").and_return(true)
    allow(migration).to receive(:valid_index?).with("idx_ie_cli_error_level_2026_12").and_return(false, false, true)
    allow(migration).to receive(:index_definition_compatible?).and_return(true)

    statements = []
    allow(migration).to receive(:execute) { |sql| statements << sql }

    migration.suppress_messages do
      migration.send(:create_regular_index, "ingest_events_partitioned_2026_12", "idx_ie_cli_error_level_2026_12")
    end

    expect(statements).to eq([
      *concurrent_limits,
      "DROP INDEX CONCURRENTLY public.idx_ie_cli_error_level_2026_12",
      *limits_reset,
      *concurrent_limits,
      "CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_ie_cli_error_level_2026_12 " \
      "ON ingest_events_partitioned_2026_12 #{leaf_definition}",
      *limits_reset
    ])
  end

  it "refuses a valid leaf index with a different definition" do
    allow(migration).to receive(:index_present?).and_return(true)
    allow(migration).to receive(:valid_index?).and_return(true)
    allow(migration).to receive(:index_definition_compatible?).and_return(false)

    expect(migration).not_to receive(:execute)
    expect do
      migration.send(:create_regular_index, "ingest_events_partitioned_2026_12", "idx_ie_cli_error_level_2026_12")
    end.to raise_error(ActiveRecord::MigrationError, /incompatible definition/)
  end

  it "asserts that every current leaf is attached and the parent is valid" do
    allow(migration).to receive(:partition_names).and_return(%w[partition_one partition_two])
    allow(migration).to receive(:attached_partition_indexes).and_return([ "public.child_one" ])
    allow(migration).to receive(:valid_index?).and_return(true)

    expect do
      migration.send(:assert_partitioned_index_complete!)
    end.to raise_error(ActiveRecord::MigrationError, /1\/2 leaf indexes attached/)
  end

  it "retains the additive index during application rollback" do
    expect(migration).not_to receive(:execute)

    migration.down
  end

  describe "the statements that queue ingest behind their lock" do
    let(:create_parent) do
      "CREATE INDEX idx_ie_cli_error_level_occurred ON ONLY public.ingest_events #{leaf_definition}"
    end
    let(:attempt) { [ "SET lock_timeout = '2s'", create_parent, "RESET lock_timeout" ] }
    let(:statements) { [] }

    before do
      allow(migration).to receive(:index_present?).and_return(false)
      allow(migration).to receive(:index_definition_compatible?).and_return(true)
      allow(migration).to receive(:sleep)
      allow(migration).to receive(:say)
    end

    def busy_for(attempts)
      failures = attempts
      allow(migration).to receive(:execute) do |sql|
        statements << sql
        next unless sql == create_parent && failures.positive?

        failures -= 1
        raise ActiveRecord::LockWaitTimeout, "busy"
      end
    end

    def create_parent_index
      migration.suppress_messages { migration.send(:ensure_partitioned_parent_index!) }
    end

    it "wait at most two seconds for the lock" do
      busy_for(0)

      create_parent_index

      expect(statements).to eq(attempt)
      expect(migration).not_to have_received(:sleep)
    end

    it "are tried again after a five second pause while the lock is busy" do
      busy_for(2)

      create_parent_index

      expect(statements).to eq(attempt * 3)
      expect(migration).to have_received(:sleep).with(5).twice
      expect(migration).to have_received(:say).with(/\Alock busy for 2s on attempt \d .* retrying in 5 s\z/, true).twice
    end

    it "stop being retried once eight minutes have gone to one statement" do
      busy_for(3)
      allow(migration).to receive(:monotonic_seconds).and_return(0, 100, 474, 475)

      expect { create_parent_index }.to raise_error(ActiveRecord::LockWaitTimeout, "busy")

      expect(statements).to eq(attempt * 3)
      expect(migration).to have_received(:sleep).twice
      expect(migration).to have_received(:say).with(/giving up, a rerun continues here/, true).once
    end
  end

  it "lifts the limits again when a resumable step fails" do
    statements = []
    allow(migration).to receive(:execute) do |sql|
      statements << sql
      raise ActiveRecord::QueryCanceled, "stuck build" if sql.start_with?("CREATE INDEX CONCURRENTLY")
    end
    allow(migration).to receive(:index_present?).and_return(false)

    expect do
      migration.suppress_messages do
        migration.send(:create_regular_index, "ingest_events_partitioned_2026_12", "idx_ie_cli_error_level_2026_12")
      end
    end.to raise_error(ActiveRecord::QueryCanceled, "stuck build")

    expect(statements.first(2)).to eq(concurrent_limits)
    expect(statements.last(2)).to eq(limits_reset)
  end

  describe "while another session is reading the table" do
    # CREATE INDEX CONCURRENTLY cannot run inside the example transaction. These
    # examples run the migration against a scratch partitioned table with the
    # columns of ingest_events, and drop it afterwards.
    self.use_transactional_tests = false

    let(:connection) { ActiveRecord::Base.connection }
    let(:probe_table) { "public.cli_error_level_probe" }
    let(:probe_parent) { "idx_cli_error_level_probe_occurred" }
    let(:probe_leaves) do
      %w[idx_ie_cli_error_level_cli_error_level_probe_2026_11 idx_ie_cli_error_level_cli_error_level_probe_2026_12]
    end
    let(:readers) { [] }

    before do
      stub_const("#{described_class}::TABLE", probe_table)
      stub_const("#{described_class}::PARENT_INDEX", probe_parent)
      connection.execute("DROP TABLE IF EXISTS #{probe_table}")
      connection.execute("CREATE TABLE #{probe_table} (LIKE public.ingest_events) PARTITION BY RANGE (occurred_at)")
      { "2026_11" => %w[2026-11-01 2026-12-01], "2026_12" => %w[2026-12-01 2027-01-01] }.each do |month, (from, to)|
        connection.execute(<<~SQL.squish)
          CREATE TABLE #{probe_table}_#{month} PARTITION OF #{probe_table}
          FOR VALUES FROM ('#{from}') TO ('#{to}')
        SQL
      end
    end

    after do
      readers.each(&:close)
      connection.execute("DROP TABLE IF EXISTS #{probe_table}")
    end

    # A session outside the connection pool that opens a transaction, reads
    # `table` in it, keeps the transaction open for `seconds`, and then commits
    # by itself.
    def hold_transaction(table, seconds, isolation: "READ COMMITTED")
      config = ActiveRecord::Base.connection_db_config.configuration_hash
      reader = PG.connect(
        { dbname: config[:database], host: config[:host], port: config[:port], user: config[:username],
          password: config[:password] }.compact
      )
      readers << reader
      reader.exec("BEGIN ISOLATION LEVEL #{isolation}")
      reader.exec("SELECT count(*) FROM #{table}")
      reader.send_query("SELECT pg_sleep(#{seconds}); COMMIT")
      reader
    end

    def hold_snapshot(seconds)
      hold_transaction(probe_table, seconds, isolation: "REPEATABLE READ")
    end

    # Records the statements the migration runs. Just before the first attach
    # it starts a query on that leaf's partition which stays open for
    # `seconds`: having planned after the leaf index was built, the query
    # holds a lock on the leaf until it ends. Returns that query's session.
    def read_partition_during_first_attach(seconds, statements: [])
      blocker = nil
      allow(migration).to receive(:execute).and_wrap_original do |original, sql|
        blocker ||= hold_transaction("#{probe_table}_2026_11", seconds) if sql.start_with?("ALTER INDEX")
        statements << sql
        original.call(sql)
      end
      -> { blocker }
    end

    def run_migration
      migration.suppress_messages { migration.up }
    end

    def clock
      Process.clock_gettime(Process::CLOCK_MONOTONIC)
    end

    def session_limits
      %w[lock_timeout statement_timeout].index_with { |name| connection.select_value("SHOW #{name}") }
    end

    def parent_valid?
      connection.select_value(<<~SQL.squish)
        SELECT indisvalid FROM pg_index WHERE indexrelid = to_regclass('public.#{probe_parent}')
      SQL
    end

    # Every index on the scratch partitions: name => [valid, attached to the parent].
    def leaf_indexes
      connection.select_rows(<<~SQL.squish).to_h { |name, valid, attached| [ name, [ valid, attached ] ] }
        SELECT leaf.relname, metadata.indisvalid, inheritance.inhparent IS NOT NULL
        FROM pg_index metadata
        JOIN pg_class leaf ON leaf.oid = metadata.indexrelid
        JOIN pg_inherits partition ON partition.inhrelid = metadata.indrelid
        LEFT JOIN pg_inherits inheritance
          ON inheritance.inhrelid = metadata.indexrelid
          AND inheritance.inhparent = to_regclass('public.#{probe_parent}')
        WHERE partition.inhparent = to_regclass('#{probe_table}')
        ORDER BY leaf.relname
      SQL
    end

    it "waits for a transaction that holds a snapshot longer than the lock limit, then finishes" do
      stub_const("#{described_class}::LOCK_TIMEOUT", "200ms")
      limits_before = session_limits
      started = clock
      hold_snapshot(1.0)

      run_migration

      expect(clock - started).to be >= 1.0
      expect(parent_valid?).to be(true)
      expect(leaf_indexes).to eq(probe_leaves.index_with { [ true, true ] })
      expect(session_limits).to eq(limits_before)
    end

    it "stops a build that outlasts the statement limit and resumes on the next run" do
      stub_const("#{described_class}::CONCURRENT_STATEMENT_TIMEOUT", "300ms")
      limits_before = session_limits
      reader = hold_snapshot(1.0)

      expect { run_migration }.to raise_error(ActiveRecord::QueryCanceled)

      expect(parent_valid?).to be(false)
      expect(leaf_indexes).to eq(probe_leaves.first => [ false, false ])
      expect(session_limits).to eq(limits_before)

      reader.get_last_result
      stub_const("#{described_class}::CONCURRENT_STATEMENT_TIMEOUT", "30s")
      run_migration

      expect(parent_valid?).to be(true)
      expect(leaf_indexes).to eq(probe_leaves.index_with { [ true, true ] })
      expect(session_limits).to eq(limits_before)
    end

    it "retries the attach until a query that read the partition after the leaf build has ended" do
      stub_const("#{described_class}::LOCK_TIMEOUT", "200ms")
      stub_const("#{described_class}::LOCK_RETRY_PAUSE_SECONDS", 0.1)
      allow(migration).to receive(:say).and_call_original
      limits_before = session_limits
      started = clock
      read_partition_during_first_attach(1.0)

      run_migration

      expect(clock - started).to be >= 1.0
      expect(migration).to have_received(:say).with(/retrying in 0\.1 s/, true).at_least(:once)
      expect(parent_valid?).to be(true)
      expect(leaf_indexes).to eq(probe_leaves.index_with { [ true, true ] })
      expect(session_limits).to eq(limits_before)
    end

    it "fails when the retry budget is spent and attaches on the next run without rebuilding" do
      stub_const("#{described_class}::LOCK_TIMEOUT", "100ms")
      stub_const("#{described_class}::LOCK_RETRY_PAUSE_SECONDS", 0.1)
      stub_const("#{described_class}::LOCK_RETRY_BUDGET_SECONDS", 0.4)
      limits_before = session_limits
      statements = []
      blocker = read_partition_during_first_attach(1.5, statements:)

      expect { run_migration }.to raise_error(ActiveRecord::LockWaitTimeout)

      expect(statements.grep(/\AALTER INDEX/).length).to be > 1
      expect(parent_valid?).to be(false)
      expect(leaf_indexes).to eq(probe_leaves.first => [ true, false ])
      expect(session_limits).to eq(limits_before)

      blocker.call.get_last_result
      statements.clear
      run_migration

      expect(statements.grep(/\ACREATE INDEX CONCURRENTLY/)).to contain_exactly(/#{probe_leaves.last}/)
      expect(parent_valid?).to be(true)
      expect(leaf_indexes).to eq(probe_leaves.index_with { [ true, true ] })
      expect(session_limits).to eq(limits_before)
    end

    it "runs each kind of statement under its own limits" do
      limits_before = session_limits
      limits = {}
      allow(migration).to receive(:execute).and_wrap_original do |original, sql|
        kind = sql[/\A(?:CREATE INDEX CONCURRENTLY|CREATE INDEX|ALTER INDEX)/]
        limits[kind] = session_limits if kind
        original.call(sql)
      end

      run_migration

      expect(limits).to eq(
        "CREATE INDEX" => { "lock_timeout" => "2s", "statement_timeout" => limits_before.fetch("statement_timeout") },
        "CREATE INDEX CONCURRENTLY" => { "lock_timeout" => "0", "statement_timeout" => "10min" },
        "ALTER INDEX" => { "lock_timeout" => "2s", "statement_timeout" => limits_before.fetch("statement_timeout") }
      )
      expect(session_limits).to eq(limits_before)
    end
  end
end
