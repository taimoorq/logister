# frozen_string_literal: true

module Logister
  class PostgresStorageReclamation
    # Limits for the nightly reclamation run, read from the environment. An
    # invalid value falls back to its default, so a typo cannot widen a bound.
    class Settings
      DEFAULT_WINDOW = "00:45-01:45"
      DISABLED_VALUES = %w[0 false off disabled].freeze
      DEFAULTS = {
        window: DEFAULT_WINDOW,
        partitions_per_run: 1,
        max_rewrite_mb: 1024,
        max_compaction_seconds: 10 * 60,
        wal_budget_mb: 4096,
        max_retained_wal_mb: 4096,
        ledger_rows_per_run: 1_000_000,
        ledger_scan_ids: TelemetryLedgerCleanup::DEFAULT_BACKLOG_SCAN_IDS
      }.freeze

      # A daily UTC time range. The end may be on the next day.
      class Window
        PATTERN = /\A\s*(\d{1,2}):(\d{2})\s*-\s*(\d{1,2}):(\d{2})\s*\z/
        MAX_DURATION = 6.hours

        attr_reader :start_minute, :duration

        def self.parse(value)
          match = value.to_s.match(PATTERN)
          return unless match

          start_hour, start_min, end_hour, end_min = match.captures.map(&:to_i)
          return unless [ start_hour, end_hour ].all? { |hour| hour < 24 } && [ start_min, end_min ].all? { |min| min < 60 }

          start_minute = start_hour * 60 + start_min
          duration = ((end_hour * 60 + end_min - start_minute) % (24 * 60)).minutes
          return unless duration.positive? && duration <= MAX_DURATION

          new(start_minute: start_minute, duration: duration)
        end

        def initialize(start_minute:, duration:)
          @start_minute = start_minute
          @duration = duration
        end

        # The occurrence of the window that contains the given time, if any.
        def range_at(time)
          time = time.utc
          midnight = time.beginning_of_day
          [ midnight - 1.day, midnight ].each do |day|
            starts_at = day + start_minute.minutes
            range = starts_at...(starts_at + duration)
            return range if range.cover?(time)
          end
          nil
        end

        def daily_at
          format("%02d:%02d", start_minute / 60, start_minute % 60)
        end

        def to_s
          end_minute = (start_minute + duration.in_minutes.to_i) % (24 * 60)
          "#{daily_at}-#{format('%02d:%02d', end_minute / 60, end_minute % 60)} UTC"
        end
      end

      attr_reader :window, :partitions_per_run, :max_rewrite_bytes, :max_compaction_seconds,
                  :wal_budget_bytes, :max_retained_wal_bytes, :disk_limit_bytes, :ledger_rows_per_run,
                  :ledger_scan_ids

      def self.from_env(env = ENV)
        new(
          enabled: !DISABLED_VALUES.include?(env.fetch("LOGISTER_STORAGE_RECLAMATION", "auto").to_s.strip.downcase),
          window: Window.parse(env.fetch("LOGISTER_STORAGE_RECLAMATION_WINDOW", DEFAULT_WINDOW)) ||
            Window.parse(DEFAULT_WINDOW),
          partitions_per_run: non_negative_integer(env, "LOGISTER_PARTITION_COMPACTION_PER_RUN", :partitions_per_run),
          max_rewrite_bytes: positive_integer(env, "LOGISTER_PARTITION_COMPACTION_MAX_REWRITE_MB", :max_rewrite_mb).megabytes,
          max_compaction_seconds: positive_integer(env, "LOGISTER_PARTITION_COMPACTION_MAX_SECONDS", :max_compaction_seconds),
          wal_budget_bytes: positive_integer(env, "LOGISTER_STORAGE_RECLAMATION_WAL_BUDGET_MB", :wal_budget_mb).megabytes,
          max_retained_wal_bytes: positive_integer(
            env, "LOGISTER_STORAGE_RECLAMATION_MAX_RETAINED_WAL_MB", :max_retained_wal_mb
          ).megabytes,
          disk_limit_bytes: optional_positive_integer(env, "LOGISTER_POSTGRES_DISK_LIMIT_MB")&.megabytes,
          ledger_rows_per_run: non_negative_integer(env, "LOGISTER_LEDGER_PRUNE_ROWS_PER_RUN", :ledger_rows_per_run),
          ledger_scan_ids: [
            positive_integer(env, "LOGISTER_LEDGER_PRUNE_SCAN_IDS", :ledger_scan_ids),
            TelemetryLedgerCleanup::MAX_BACKLOG_SCAN_IDS
          ].min
        )
      end

      def self.positive_integer(env, name, default_key)
        value = optional_positive_integer(env, name)
        value || DEFAULTS.fetch(default_key)
      end

      def self.non_negative_integer(env, name, default_key)
        value = Integer(env.fetch(name, DEFAULTS.fetch(default_key)).to_s.strip, 10)
        value.negative? ? DEFAULTS.fetch(default_key) : value
      rescue ArgumentError, TypeError
        DEFAULTS.fetch(default_key)
      end

      def self.optional_positive_integer(env, name)
        raw = env[name].to_s.strip
        return if raw.empty?

        value = Integer(raw, 10)
        value.positive? ? value : nil
      rescue ArgumentError, TypeError
        nil
      end
      private_class_method :positive_integer, :non_negative_integer, :optional_positive_integer

      def initialize(enabled: true, window: Window.parse(DEFAULT_WINDOW),
                     partitions_per_run: DEFAULTS[:partitions_per_run],
                     max_rewrite_bytes: DEFAULTS[:max_rewrite_mb].megabytes,
                     max_compaction_seconds: DEFAULTS[:max_compaction_seconds],
                     wal_budget_bytes: DEFAULTS[:wal_budget_mb].megabytes,
                     max_retained_wal_bytes: DEFAULTS[:max_retained_wal_mb].megabytes,
                     disk_limit_bytes: nil,
                     ledger_rows_per_run: DEFAULTS[:ledger_rows_per_run],
                     ledger_scan_ids: DEFAULTS[:ledger_scan_ids])
        @enabled = enabled
        @window = window
        @partitions_per_run = partitions_per_run
        @max_rewrite_bytes = max_rewrite_bytes
        @max_compaction_seconds = max_compaction_seconds
        @wal_budget_bytes = wal_budget_bytes
        @max_retained_wal_bytes = max_retained_wal_bytes
        @disk_limit_bytes = disk_limit_bytes
        @ledger_rows_per_run = ledger_rows_per_run
        @ledger_scan_ids = ledger_scan_ids
      end

      def enabled?
        @enabled
      end

      def to_h
        {
          enabled: enabled?,
          window: window.to_s,
          partitions_per_run: partitions_per_run,
          max_rewrite_bytes: max_rewrite_bytes,
          max_compaction_seconds: max_compaction_seconds,
          wal_budget_bytes: wal_budget_bytes,
          max_retained_wal_bytes: max_retained_wal_bytes,
          disk_limit_bytes: disk_limit_bytes,
          ledger_rows_per_run: ledger_rows_per_run,
          ledger_scan_ids: ledger_scan_ids
        }
      end
    end
  end
end
