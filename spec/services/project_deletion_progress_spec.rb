# frozen_string_literal: true

require "rails_helper"

RSpec.describe ProjectDeletionProgress do
  let(:project) { create(:project) }
  let(:purge) { Logister::ProjectPurgeRequest.new(project: project, requested_by: project.user, enqueue: false).call }
  let(:progress) { described_class.new(purge: purge.reload) }

  def update_step(store, **attributes)
    purge.steps.find_by!(store_name: store).update!(**attributes)
  end

  it "says what each finished stage removed, with its numbers" do
    update_step("archives", status: "completed", result: { objects: 1_117 })
    update_step("clickhouse", status: "skipped")
    update_step("postgresql", status: "completed", result: { deleted_ingest_events: 242_000, deleted_trace_spans: 351 })

    expect(progress.stages.map { |stage| [ stage.state, stage.text ] }).to eq([
      [ :done, "Stopped accepting data" ],
      [ :done, "Removed 1,117 files from archive storage" ],
      [ :done, "No analytics data to remove" ],
      [ :done, "Removed all issues, and 242,351 events and traces" ],
      [ :current, "Clearing cached data" ]
    ])
  end

  it "does not call a stage that waits for a set time paused" do
    update_step("clickhouse", status: "awaiting_external", result: { retry_at: 1.minute.from_now.iso8601 })
    update_step("archives", status: "completed")
    purge.update!(status: "awaiting_external")

    expect(progress).to have_attributes(paused?: false, paused_while: nil, reported_reason: nil)
  end

  it "is paused when a stage waits for someone or failed" do
    update_step("archives", status: "awaiting_external", result: { reason: "archive storage is not configured" })
    purge.update!(status: "awaiting_external")

    expect(progress).to have_attributes(paused?: true, paused_while: "removing archives from storage", reported_reason: "archive storage is not configured")
    expect(progress.stages.map(&:state)).to eq(%i[done paused upcoming upcoming upcoming])
  end
end
