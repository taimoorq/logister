# frozen_string_literal: true

module Logister
  class PostgresStorageReclamation
    # Progress kept between nightly runs in Sidekiq's Redis: the ledger sweep
    # cursor and partitions whose compaction recently timed out. Losing it is
    # safe. The sweep starts a new pass from the first outbox row, and a
    # partition may be tried again one night early.
    class State
      KEY = "logister:postgres_storage_reclamation:state"
      TTL = 120.days

      LedgerCursor = Struct.new(:after_id, :through_id, :completed_at, keyword_init: true) do
        def in_progress?
          through_id.present? && completed_at.nil?
        end
      end

      def ledger_cursor
        values = read
        LedgerCursor.new(
          after_id: integer(values["ledger_after_id"]),
          through_id: integer(values["ledger_through_id"]),
          completed_at: time(values["ledger_completed_at"])
        )
      end

      def save_ledger_cursor(after_id:, through_id:, completed_at: nil)
        write(
          "ledger_after_id" => after_id.to_i.to_s,
          "ledger_through_id" => through_id.to_i.to_s,
          "ledger_completed_at" => completed_at ? completed_at.utc.iso8601 : ""
        )
      end

      def compaction_timed_out_at(partition)
        time(read["compaction_timeout:#{partition}"])
      end

      def record_compaction_timeout(partition, at:)
        write("compaction_timeout:#{partition}" => at.utc.iso8601)
      end

      private

      def read
        Sidekiq.redis { |redis| redis.hgetall(KEY) } || {}
      rescue StandardError => error
        Rails.logger.warn("postgres storage reclamation state unavailable: #{error.class} #{error.message}")
        {}
      end

      def write(values)
        Sidekiq.redis do |redis|
          values.each { |field, value| redis.hset(KEY, field, value) }
          redis.expire(KEY, TTL.to_i)
        end
      rescue StandardError => error
        Rails.logger.warn("postgres storage reclamation state not saved: #{error.class} #{error.message}")
      end

      def integer(value)
        Integer(value, 10) if value.present?
      rescue ArgumentError
        nil
      end

      def time(value)
        Time.iso8601(value) if value.present?
      rescue ArgumentError
        nil
      end
    end
  end
end
