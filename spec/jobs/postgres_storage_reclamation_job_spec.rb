# frozen_string_literal: true

require "rails_helper"

RSpec.describe PostgresStorageReclamationJob, type: :job do
  it "runs nightly at the start of the reclamation window on the maintenance queue" do
    expect(described_class.queue_name).to eq("maintenance")
    expect(described_class.sidekiq_recurring_daily_at).to eq("00:45")
    expect(Logister::SidekiqRecurringScheduler::JOBS).to include(described_class)
  end

  it "logs each pass and warns about skips an operator should look at" do
    result = {
      status: "completed",
      compaction: {
        status: "done",
        compacted: [],
        skipped: [ { name: "public.ingest_events_partitioned_2026_05", reason: "rewrite_too_large" } ]
      },
      ledger: { status: "done", pruned_outbox_events: 500, stopped_by: "window_closing" }
    }
    allow(Logister::PostgresStorageReclamation).to receive(:call).and_return(result)
    allow(Rails.logger).to receive(:info)
    allow(Rails.logger).to receive(:warn)

    described_class.perform_now

    expect(Rails.logger).to have_received(:info).with(include("postgres_storage_reclamation", "pruned_outbox_events"))
    expect(Rails.logger).to have_received(:warn).once.with(
      include("needs operator attention", "ingest_events_partitioned_2026_05", "rewrite_too_large")
    )
  end

  it "stays quiet when a pass is held for an ordinary reason" do
    allow(Logister::PostgresStorageReclamation).to receive(:call)
      .and_return(status: "completed", compaction: { status: "held", reason: "retention_active" },
                  ledger: { status: "held", reason: "pass_complete" })
    allow(Rails.logger).to receive(:warn)

    described_class.perform_now

    expect(Rails.logger).not_to have_received(:warn)
  end
end
