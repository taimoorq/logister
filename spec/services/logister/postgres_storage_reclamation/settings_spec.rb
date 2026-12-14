# frozen_string_literal: true

require "rails_helper"

RSpec.describe Logister::PostgresStorageReclamation::Settings do
  describe ".from_env" do
    it "defaults to a nightly hour before the retention sweep with bounded work" do
      settings = described_class.from_env({})

      expect(settings).to be_enabled
      expect(settings.to_h).to include(
        window: "00:45-01:45 UTC",
        partitions_per_run: 1,
        max_rewrite_bytes: 1.gigabyte,
        max_compaction_seconds: 600,
        wal_budget_bytes: 4.gigabytes,
        max_retained_wal_bytes: 4.gigabytes,
        disk_limit_bytes: nil,
        ledger_rows_per_run: 1_000_000,
        ledger_scan_ids: 50_000
      )
    end

    it "reads overrides and lets zero turn off one step" do
      settings = described_class.from_env(
        "LOGISTER_STORAGE_RECLAMATION_WINDOW" => "23:30-00:30",
        "LOGISTER_PARTITION_COMPACTION_PER_RUN" => "0",
        "LOGISTER_POSTGRES_DISK_LIMIT_MB" => "92160",
        "LOGISTER_STORAGE_RECLAMATION_WAL_BUDGET_MB" => "2048",
        "LOGISTER_LEDGER_PRUNE_SCAN_IDS" => "20000"
      )

      expect(settings.window.to_s).to eq("23:30-00:30 UTC")
      expect(settings.partitions_per_run).to eq(0)
      expect(settings.disk_limit_bytes).to eq(90.gigabytes)
      expect(settings.wal_budget_bytes).to eq(2.gigabytes)
      expect(settings.ledger_scan_ids).to eq(20_000)
    end

    it "falls back to the defaults for invalid values instead of widening a bound" do
      settings = described_class.from_env(
        "LOGISTER_STORAGE_RECLAMATION_WINDOW" => "01:00-09:00",
        "LOGISTER_PARTITION_COMPACTION_MAX_REWRITE_MB" => "-5",
        "LOGISTER_LEDGER_PRUNE_ROWS_PER_RUN" => "lots",
        "LOGISTER_LEDGER_PRUNE_SCAN_IDS" => "0",
        "LOGISTER_POSTGRES_DISK_LIMIT_MB" => "0"
      )

      expect(settings.window.to_s).to eq("00:45-01:45 UTC")
      expect(settings.max_rewrite_bytes).to eq(1.gigabyte)
      expect(settings.ledger_rows_per_run).to eq(1_000_000)
      expect(settings.ledger_scan_ids).to eq(50_000)
      expect(settings.disk_limit_bytes).to be_nil
      expect(described_class.from_env("LOGISTER_LEDGER_PRUNE_SCAN_IDS" => "5000000").ledger_scan_ids).to eq(1_000_000)
    end

    it "can be turned off" do
      expect(described_class.from_env("LOGISTER_STORAGE_RECLAMATION" => "off")).not_to be_enabled
      expect(described_class.from_env("LOGISTER_STORAGE_RECLAMATION" => "false")).not_to be_enabled
    end
  end

  describe described_class::Window do
    it "finds the occurrence that contains a time, including one that crosses midnight" do
      window = described_class.parse("23:30-00:30")

      expect(window.daily_at).to eq("23:30")
      expect(window.range_at(Time.utc(2026, 12, 14, 0, 10))).to eq(
        Time.utc(2026, 12, 13, 23, 30)...Time.utc(2026, 12, 14, 0, 30)
      )
      expect(window.range_at(Time.utc(2026, 12, 14, 23, 45)).begin).to eq(Time.utc(2026, 12, 14, 23, 30))
      expect(window.range_at(Time.utc(2026, 12, 14, 0, 30))).to be_nil
    end

    it "rejects malformed, empty and overlong windows" do
      expect(described_class.parse("1am-2am")).to be_nil
      expect(described_class.parse("01:00-01:00")).to be_nil
      expect(described_class.parse("25:00-01:00")).to be_nil
      expect(described_class.parse("00:00-06:01")).to be_nil
    end
  end
end
