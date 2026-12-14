# frozen_string_literal: true

module Logister
  class PostgresStorageReclamation
    # Database signals the reclamation run checks before and during its work.
    # Each query works for an ordinary database owner. A signal that needs a
    # privilege the role lacks returns nil instead of failing the run.
    class Guard
      def initialize(connection: ActiveRecord::Base.connection)
        @connection = connection
      end

      # Any active run may still delete rows from an expired month.
      def retention_active?
        ProjectRetentionRun.active.where(dry_run: false).exists?
      end

      # A run that is deleting right now competes for the same disk.
      def retention_running?
        ProjectRetentionRun.where(status: "running", dry_run: false).exists?
      end

      def wal_lsn
        select_value("SELECT pg_current_wal_insert_lsn()::text")
      end

      # WAL written by the whole cluster since the given position.
      def wal_bytes_since(lsn)
        select_value("SELECT pg_wal_lsn_diff(pg_current_wal_insert_lsn(), #{connection.quote(lsn)}::pg_lsn)::bigint").to_i
      end

      # WAL that a replication slot keeps from being recycled, for example
      # behind a lagging replica. Nil when there is no slot.
      def retained_wal_bytes
        safely do
          next unless select_value("SELECT has_table_privilege('pg_catalog.pg_replication_slots', 'SELECT')")

          select_value(<<~SQL.squish)&.to_i
            SELECT MAX(pg_wal_lsn_diff(pg_current_wal_insert_lsn(), restart_lsn))::bigint
            FROM pg_catalog.pg_replication_slots
            WHERE restart_lsn IS NOT NULL
          SQL
        end
      end

      # Data in the default tablespace for every database on the cluster, plus
      # the WAL directory when the role may list it, or max_wal_size otherwise.
      def used_disk_bytes
        safely do
          data_bytes = select_value("SELECT pg_tablespace_size('pg_default')").to_i
          data_bytes + (wal_directory_bytes || max_wal_size_bytes)
        end
      end

      private

      attr_reader :connection

      def wal_directory_bytes
        return unless select_value("SELECT has_function_privilege('pg_catalog.pg_ls_waldir()', 'EXECUTE')")

        select_value("SELECT COALESCE(SUM(size), 0)::bigint FROM pg_catalog.pg_ls_waldir()").to_i
      end

      def max_wal_size_bytes
        select_value("SELECT pg_size_bytes(current_setting('max_wal_size'))").to_i
      end

      # A savepoint keeps a refused query from aborting a caller's transaction.
      def safely(&block)
        connection.transaction(requires_new: true, &block)
      rescue ActiveRecord::StatementInvalid => error
        Rails.logger.warn("postgres storage reclamation signal unavailable: #{error.class} #{error.message.lines.first&.strip}")
        nil
      end

      def select_value(sql)
        connection.select_value(sql)
      end
    end
  end
end
