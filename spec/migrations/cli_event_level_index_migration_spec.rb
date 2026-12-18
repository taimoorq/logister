# frozen_string_literal: true

require "rails_helper"
require Rails.root.join("db/migrate/20261218010000_add_cli_event_level_index")

RSpec.describe AddCliEventLevelIndex do
  subject(:migration) { described_class.new }

  let(:parent) { described_class::PARENT_INDEX }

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

  it "names each leaf index after its partition" do
    expect(migration.send(:child_index_name, "ingest_events_partitioned_2026_12")).to eq("idx_ie_cli_level_2026_12")
    expect(migration.send(:child_index_name, "public.ingest_events_partitioned_default")).to eq("idx_ie_cli_level_default")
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
    allow(migration).to receive(:index_present?).with("idx_ie_cli_level_2026_12").and_return(true)
    allow(migration).to receive(:valid_index?).with("idx_ie_cli_level_2026_12").and_return(false, false, true)
    allow(migration).to receive(:index_definition_compatible?).and_return(true)

    expect(migration).to receive(:execute).with("DROP INDEX CONCURRENTLY public.idx_ie_cli_level_2026_12").ordered
    expect(migration).to receive(:execute).with(
      "CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_ie_cli_level_2026_12 " \
      "ON ingest_events_partitioned_2026_12 USING btree (project_id, level, occurred_at DESC, uuid DESC)"
    ).ordered

    migration.send(:create_regular_index, "ingest_events_partitioned_2026_12", "idx_ie_cli_level_2026_12")
  end

  it "refuses a valid leaf index with a different definition" do
    allow(migration).to receive(:index_present?).and_return(true)
    allow(migration).to receive(:valid_index?).and_return(true)
    allow(migration).to receive(:index_definition_compatible?).and_return(false)

    expect(migration).not_to receive(:execute)
    expect do
      migration.send(:create_regular_index, "ingest_events_partitioned_2026_12", "idx_ie_cli_level_2026_12")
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

  it "bounds lock waits and restores the session setting when a resumable step fails" do
    expect(migration).to receive(:execute).with("SET lock_timeout = '5s'").ordered
    expect(migration).to receive(:execute).with("RESET lock_timeout").ordered

    expect do
      migration.send(:with_lock_timeout) { raise ActiveRecord::LockWaitTimeout, "busy partition" }
    end.to raise_error(ActiveRecord::LockWaitTimeout, "busy partition")
  end
end
