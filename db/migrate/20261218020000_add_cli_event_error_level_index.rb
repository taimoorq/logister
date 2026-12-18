# frozen_string_literal: true

# Lets a CLI event search for error-level events (level=error, level=fatal)
# read them newest first, instead of walking every event in the time range to
# find them. The index holds only error-level events, so on a project whose
# events are mostly metrics it stays a small fraction of the table.
class AddCliEventErrorLevelIndex < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  TABLE = "public.ingest_events"
  # Creating the parent index and attaching a leaf index take locks that ingest
  # and reads queue behind. One attempt waits this long for its lock, so it
  # holds that traffic for two seconds at most. Ordinary queries end sooner
  # than that, so the first attempt normally succeeds.
  LOCK_TIMEOUT = "2s"
  # A longer query in the way fails every attempt until it ends, so the
  # statement is tried again after a pause. Five seconds lets the requests
  # that queued behind an attempt finish, which takes them milliseconds, and
  # keeps traffic held for at most two seconds in every seven while waiting.
  LOCK_RETRY_PAUSE_SECONDS = 5
  # How long one such statement keeps trying before the migration fails. Eight
  # minutes outlasts the longest query seen on the table (about six minutes),
  # and with the ten-minute limit below it keeps one partition's build and
  # attach inside the release command's 30 minutes.
  LOCK_RETRY_BUDGET_SECONDS = 8 * 60
  # Longest run of one CREATE or DROP INDEX CONCURRENTLY, including its wait
  # for transactions that were already open. Ten minutes covers the estimated
  # build of production's largest partition when this was written (under two
  # minutes) plus the longest query seen on the table (about six minutes), and
  # is a third of the release command's 30 minutes (--release-command-timeout
  # in .github/workflows/release.yml), so one stuck wait cannot use all of it.
  CONCURRENT_STATEMENT_TIMEOUT = "10min"
  PARENT_INDEX = "idx_ie_cli_error_level_occurred"
  CHILD_INDEX_PREFIX = "idx_ie_cli_error_level"
  # Written the way pg_get_indexdef prints it back, so an existing index can
  # be compared with it. An IN list does not survive that round trip. The
  # levels are the ones the CLI API counts as errors
  # (Api::V1::Cli::EventFiltering::EVENT_ERROR_LEVELS).
  DEFINITION = <<~SQL.squish
    USING btree (project_id, occurred_at DESC, uuid DESC)
    WHERE (((level)::text = 'error'::text) OR ((level)::text = 'fatal'::text))
  SQL

  def up
    if partitioned_table?
      create_partitioned_index
    else
      create_regular_index(TABLE, PARENT_INDEX)
    end
  end

  def down
    # This additive index is safe for the prior application version. Keep it
    # during application rollback: dropping a partitioned parent cascades
    # through every attached child under a blocking, non-concurrent lock and
    # discards resumable deployment work.
  end

  private

  # This migration is deliberately resumable: when a limit below stops it, a
  # later deploy continues from the valid indexes already completed.

  # Creating the parent index and attaching a leaf index take locks that ingest
  # and reads queue behind, so each attempt gives up after LOCK_TIMEOUT instead
  # of holding that queue. A query that is still using the partition fails
  # every attempt until it ends, so the statement is tried again after a
  # pause, for up to LOCK_RETRY_BUDGET_SECONDS.
  def execute_with_lock_timeout(sql)
    started = monotonic_seconds
    attempt = 1
    begin
      with_session_settings(lock_timeout: LOCK_TIMEOUT) { execute sql }
    rescue ActiveRecord::LockWaitTimeout
      waited = monotonic_seconds - started
      if waited + LOCK_RETRY_PAUSE_SECONDS >= LOCK_RETRY_BUDGET_SECONDS
        say "lock still busy after #{attempt} attempts over #{waited.round} s; giving up, a rerun continues here", true
        raise
      end

      say "lock busy for #{LOCK_TIMEOUT} on attempt #{attempt} (#{waited.round} s so far); " \
          "retrying in #{LOCK_RETRY_PAUSE_SECONDS} s", true
      sleep LOCK_RETRY_PAUSE_SECONDS
      attempt += 1
      retry
    end
  end

  # A concurrent build or drop waits for every transaction that was open
  # before it, and PostgreSQL counts that wait against lock_timeout: with a
  # lock limit, one query that outlives it cancels the statement and leaves an
  # invalid index. While it waits it holds only SHARE UPDATE EXCLUSIVE, which
  # blocks neither reads nor writes, so it runs without a lock limit and is
  # bounded by CONCURRENT_STATEMENT_TIMEOUT instead.
  def execute_concurrently(sql)
    with_session_settings(lock_timeout: "0", statement_timeout: CONCURRENT_STATEMENT_TIMEOUT) { execute sql }
  end

  def with_session_settings(settings)
    settings.each { |name, value| execute "SET #{name} = #{quote(value)}" }
    yield
  ensure
    settings.each_key { |name| execute "RESET #{name}" }
  end

  def monotonic_seconds
    Process.clock_gettime(Process::CLOCK_MONOTONIC)
  end

  def create_partitioned_index
    ensure_partitioned_parent_index!
    partition_names.each do |partition|
      # A partition created after the parent index already has its own leaf
      # index, built and attached by PostgreSQL under a name of its choosing.
      next if partition_index_attached?(partition)

      child_index = child_index_name(partition)
      create_regular_index(partition, child_index)
      execute_with_lock_timeout <<~SQL.squish
        ALTER INDEX public.#{PARENT_INDEX}
        ATTACH PARTITION public.#{child_index}
      SQL
    end
    assert_partitioned_index_complete!
  end

  def create_regular_index(table, index)
    if index_present?(index) && valid_index?(index)
      return if index_definition_compatible?(index, table:, only: false)

      raise ActiveRecord::MigrationError, "#{index} exists with an incompatible definition"
    end

    drop_invalid_index_concurrently(index)
    execute_concurrently <<~SQL.squish
      CREATE INDEX CONCURRENTLY IF NOT EXISTS #{index}
      ON #{table} #{DEFINITION}
    SQL
    return if valid_index?(index) && index_definition_compatible?(index, table:, only: false)

    raise ActiveRecord::MigrationError, "#{index} was not created with the expected definition"
  end

  def partition_names
    select_values(<<~SQL.squish)
      SELECT relid::regclass::text
      FROM pg_partition_tree(#{quote(TABLE)}::regclass)
      WHERE relid <> #{quote(TABLE)}::regclass
        AND isleaf
      ORDER BY relid::regclass::text
    SQL
  end

  def child_index_name(partition)
    suffix = partition.split(".").last.sub(/^ingest_events_partitioned_/, "").gsub(/[^a-zA-Z0-9_]/, "_")
    "#{CHILD_INDEX_PREFIX}_#{suffix.last(35)}"
  end

  def partitioned_table?
    select_value(<<~SQL.squish)
      SELECT EXISTS (
        SELECT 1 FROM pg_partitioned_table
        WHERE partrelid = to_regclass(#{quote(TABLE)})
      )
    SQL
  end

  def partition_index_attached?(partition)
    select_value(<<~SQL.squish)
      SELECT EXISTS (
        SELECT 1 FROM pg_inherits inheritance
        JOIN pg_index child ON child.indexrelid = inheritance.inhrelid
        WHERE inheritance.inhparent = to_regclass(#{quote("public.#{PARENT_INDEX}")})
          AND child.indrelid = to_regclass(#{quote(partition)})
      )
    SQL
  end

  def attached_partition_indexes
    select_values(<<~SQL.squish)
      SELECT child.oid::regclass::text
      FROM pg_inherits inheritance
      JOIN pg_class child ON child.oid = inheritance.inhrelid
      WHERE inheritance.inhparent = to_regclass(#{quote("public.#{PARENT_INDEX}")})
    SQL
  end

  # A partitioned parent created with ON ONLY is intentionally invalid until
  # every leaf index is attached. Preserve that compatible parent on retries so
  # PostgreSQL does not cascade-drop already-built children under a blocking
  # non-concurrent lock.
  def ensure_partitioned_parent_index!
    if index_present?(PARENT_INDEX)
      return if index_definition_compatible?(PARENT_INDEX, table: TABLE, only: true)

      raise ActiveRecord::MigrationError, "#{PARENT_INDEX} exists with an incompatible definition"
    end

    execute_with_lock_timeout <<~SQL.squish
      CREATE INDEX #{PARENT_INDEX}
      ON ONLY #{TABLE} #{DEFINITION}
    SQL
    return if index_definition_compatible?(PARENT_INDEX, table: TABLE, only: true)

    raise ActiveRecord::MigrationError, "#{PARENT_INDEX} was not created with the expected definition"
  end

  def drop_invalid_index_concurrently(index_name)
    return unless index_present?(index_name)
    return if valid_index?(index_name)

    execute_concurrently "DROP INDEX CONCURRENTLY public.#{index_name}"
  end

  def index_present?(index_name)
    select_value(<<~SQL.squish)
      SELECT EXISTS (
        SELECT 1 FROM pg_class relation
        JOIN pg_namespace namespace ON namespace.oid = relation.relnamespace
        WHERE namespace.nspname = 'public'
          AND relation.relkind IN ('i', 'I')
          AND relation.relname = #{quote(index_name)}
      )
    SQL
  end

  def valid_index?(index_name)
    select_value(<<~SQL.squish) == true
      SELECT COALESCE((
        SELECT metadata.indisvalid
        FROM pg_index metadata
        WHERE metadata.indexrelid = to_regclass(#{quote("public.#{index_name}")})
      ), false)
    SQL
  end

  def index_definition_compatible?(index_name, table:, only:)
    actual = select_value(<<~SQL.squish)
      SELECT pg_get_indexdef(to_regclass(#{quote("public.#{index_name}")}))
    SQL
    expected_table = table.include?(".") ? table : "public.#{table}"
    expected = "CREATE INDEX #{index_name} ON #{'ONLY ' if only}#{expected_table} #{DEFINITION}"
    normalize_index_definition(actual) == normalize_index_definition(expected)
  end

  def normalize_index_definition(definition)
    definition.to_s.gsub(/\s+ASC\b/i, "").squish
  end

  def assert_partitioned_index_complete!
    expected_children = partition_names.length
    attached_children = attached_partition_indexes.length
    return if valid_index?(PARENT_INDEX) && attached_children == expected_children

    raise ActiveRecord::MigrationError,
          "#{PARENT_INDEX} is incomplete (#{attached_children}/#{expected_children} leaf indexes attached)"
  end
end
