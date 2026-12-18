# frozen_string_literal: true

require "rails_helper"

RSpec.describe Logister::PostgresStorageReclamation::Guard do
  subject(:guard) { described_class.new }

  it "reads WAL position, slot retention and disk use from the database" do
    lsn = guard.wal_lsn
    create(:project)

    expect(lsn).to match(%r{\A\h+/\h+\z})
    expect(guard.wal_bytes_since(lsn)).to be_positive
    expect(guard.retained_wal_bytes).to be_nil.or be >= 0
    expect(guard.used_disk_bytes).to be > 0
  end

  it "tells an active retention run from one that is deleting now" do
    run = create(:project_retention_run, status: "waiting", dry_run: false)
    create(:project_retention_run, status: "running", dry_run: true)

    expect(guard.retention_active?).to be(true)
    expect(guard.retention_running?).to be(false)

    run.update!(status: "running")

    expect(guard.retention_running?).to be(true)
  end

  it "returns nil for a signal the role cannot read, and keeps the caller's transaction usable" do
    connection = ActiveRecord::Base.connection
    allow(connection).to receive(:select_value).and_call_original
    allow(connection).to receive(:select_value).with(/pg_tablespace_size/)
                                               .and_wrap_original do |original, *|
      original.call("SELECT pg_tablespace_size('logister_missing_tablespace')")
    end

    expect(guard.used_disk_bytes).to be_nil
    expect(connection.select_value("SELECT 1")).to eq(1)
  end
end
