# frozen_string_literal: true

require "rails_helper"

RSpec.describe IngestEventsPartitionMaintenanceJob, type: :job do
  it "creates future partitions, retires empty expired ones, and notes partitions left for nightly compaction" do
    candidate = {
      name: "public.ingest_events_partitioned_2026_05",
      total_bytes: 3_100_000_000,
      estimated_reclaimable_bytes: 3_080_000_000
    }
    partitioning = instance_double(
      Logister::IngestEventsPartitioning,
      ensure_future_partitions: { blocked_partitions: [] },
      retire_expired_partitions: { retired_partitions: [], skipped_partitions: [] },
      compaction_candidates: [ candidate ]
    )
    allow(Logister::IngestEventsPartitioning).to receive(:new).and_return(partitioning)
    allow(Rails.logger).to receive(:info)
    allow(Rails.logger).to receive(:warn)

    described_class.perform_now

    expect(described_class.queue_name).to eq("maintenance")
    expect(partitioning).to have_received(:ensure_future_partitions)
    expect(partitioning).to have_received(:retire_expired_partitions)
    expect(Rails.logger).to have_received(:info).with(include("awaiting nightly compaction", "ingest_events_partitioned_2026_05"))
    expect(Rails.logger).not_to have_received(:warn)
  end

  it "asks an operator to compact when nightly reclamation is turned off" do
    partitioning = instance_double(
      Logister::IngestEventsPartitioning,
      ensure_future_partitions: { blocked_partitions: [] },
      retire_expired_partitions: { retired_partitions: [], skipped_partitions: [] },
      compaction_candidates: [ { name: "public.ingest_events_partitioned_2026_06", total_bytes: 1, estimated_reclaimable_bytes: 1 } ]
    )
    allow(Logister::IngestEventsPartitioning).to receive(:new).and_return(partitioning)
    allow(Logister::PostgresStorageReclamation::Settings).to receive(:from_env)
      .and_return(Logister::PostgresStorageReclamation::Settings.new(enabled: false))
    allow(Rails.logger).to receive(:warn)

    described_class.perform_now

    expect(Rails.logger).to have_received(:warn).with(include("need operator compaction", "ingest_events_partitioned_2026_06"))
  end
end
