# frozen_string_literal: true

# Lets a CLI event search for error-level events (level=error, level=fatal)
# read them newest first, instead of walking every event in the time range to
# find them. The index holds only error-level events, so on a project whose
# events are mostly metrics it stays a small fraction of the table.
class AddCliEventErrorLevelIndex < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  TABLE = "public.ingest_events"
  LOCK_TIMEOUT = "5s"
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
    with_lock_timeout do
      if partitioned_table?
        create_partitioned_index
      else
        create_regular_index(TABLE, PARENT_INDEX)
      end
    end
  end

  def down
    # This additive index is safe for the prior application version. Keep it
    # during application rollback: dropping a partitioned parent cascades
    # through every attached child under a blocking, non-concurrent lock and
    # discards resumable deployment work.
  end

  private

  # This migration is deliberately resumable. Bound every DDL lock wait for
  # parent creation, concurrent child creation/drop, and partition attachment;
  # a later deploy can retry from the valid indexes already completed.
  def with_lock_timeout
    execute "SET lock_timeout = #{quote(LOCK_TIMEOUT)}"
    yield
  ensure
    execute "RESET lock_timeout"
  end

  def create_partitioned_index
    ensure_partitioned_parent_index!
    partition_names.each do |partition|
      # A partition created after the parent index already has its own leaf
      # index, built and attached by PostgreSQL under a name of its choosing.
      next if partition_index_attached?(partition)

      child_index = child_index_name(partition)
      create_regular_index(partition, child_index)
      execute <<~SQL.squish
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
    execute <<~SQL.squish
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

    execute <<~SQL.squish
      CREATE INDEX #{PARENT_INDEX}
      ON ONLY #{TABLE} #{DEFINITION}
    SQL
    return if index_definition_compatible?(PARENT_INDEX, table: TABLE, only: true)

    raise ActiveRecord::MigrationError, "#{PARENT_INDEX} was not created with the expected definition"
  end

  def drop_invalid_index_concurrently(index_name)
    return unless index_present?(index_name)
    return if valid_index?(index_name)

    execute "DROP INDEX CONCURRENTLY public.#{index_name}"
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
