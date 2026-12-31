# frozen_string_literal: true

require "rails_helper"

RSpec.describe BoundedRowCount do
  let(:project) { create(:project) }
  let(:api_key) { create(:api_key, project: project, user: project.user) }

  def insert(count)
    insert_events(project:, api_key:, times: Array.new(count) { |index| (index + 1).minutes.ago }, event_type: :log)
  end

  it "counts an empty relation exactly" do
    result = described_class.call(project.ingest_events, limit: 5)

    expect(result).to have_attributes(count: 0, exact?: true, approximate?: false, zero?: true)
  end

  it "counts exactly up to and including the limit" do
    insert(5)

    expect(described_class.call(project.ingest_events, limit: 5)).to have_attributes(count: 5, exact?: true)
  end

  it "reports an estimate, never below the limit, once the limit is passed" do
    insert(8)

    result = described_class.call(project.ingest_events, limit: 5)

    expect(result).to have_attributes(exact?: false, approximate?: true)
    expect(result.count).to be >= 5
  end

  it "reads at most one row past the limit and never runs an unbounded count" do
    insert(8)

    queries = capture_sql { described_class.call(project.ingest_events.order(:occurred_at), limit: 5) }

    expect(queries.size).to eq(2)
    expect(queries.first).to match(/LIMIT (6|\$\d)/).and include("COUNT(*)")
    expect(queries.last).to start_with("EXPLAIN (FORMAT JSON)")
    expect(queries.join).not_to include("ORDER BY")
  end

  it "uses one query when the count is within the limit" do
    insert(3)

    expect(capture_sql { described_class.call(project.ingest_events, limit: 5) }.size).to eq(1)
  end

  it "rounds the planner estimate to two significant digits" do
    insert(8)
    counter = described_class.new(project.ingest_events, limit: 5)
    allow(counter).to receive(:planner_estimate).and_return(2_437_812)

    expect(counter.call).to have_attributes(count: 2_400_000, exact?: false)
  end

  it "does not report an estimate below the rows it saw" do
    insert(8)
    counter = described_class.new(project.ingest_events, limit: 5)
    allow(counter).to receive(:planner_estimate).and_return(1)

    expect(counter.call.count).to eq(5)
  end

  it "adds results, staying exact only when both parts are" do
    exact = described_class.exact(40)
    estimate = described_class::Result.new(count: 1_000, exact: false)

    expect(exact + described_class.exact(2)).to have_attributes(count: 42, exact?: true)
    expect(exact + estimate).to have_attributes(count: 1_040, exact?: false)
    expect(exact.to_i).to eq(40)
  end

  it "rejects a limit that is not positive" do
    expect { described_class.new(project.ingest_events, limit: 0) }.to raise_error(ArgumentError)
  end
end
