# frozen_string_literal: true

require "rails_helper"

RSpec.describe InstanceConfiguration::AnalyticsMove do
  def check(current: true, **facts)
    InstanceConfiguration::ServiceChecks::Check.new(
      service: "clickhouse", passed: false, summary: "Checked.", checked_at: Time.current, checked_by: nil,
      destination_host: nil, facts: facts.transform_keys(&:to_s), current: current
    )
  end

  def done(move)
    move.steps.select(&:done).map(&:key)
  end

  it "has not started while ClickHouse is disabled" do
    move = described_class.new(mode: "disabled", check: nil)

    expect(move).to have_attributes(started?: false, finished?: false, done_count: 0, total: 5)
    expect(move.current_step).to have_attributes(number: 1, key: :connect, title: "Connect ClickHouse")
  end

  it "counts the steps done in order from what the last check found" do
    move = described_class.new(mode: "dual_write", check: check(healthy: true, ready: true, ready_for_reads: false))

    expect(done(move)).to eq(%i[connect prepare copy_new])
    expect(move).to have_attributes(started?: true, finished?: false, done_count: 3)
    expect(move.current_step).to have_attributes(number: 4, title: "Copy the history and check it")
  end

  it "does not count steps past one that is still to do" do
    move = described_class.new(mode: "dual_write", check: nil)

    expect(done(move)).to eq(%i[copy_new])
    expect(move.done_count).to eq(0)
    expect(move.current_step.number).to eq(1)
  end

  it "ignores a check of settings that are no longer in effect" do
    move = described_class.new(mode: "dual_write", check: check(current: false, healthy: true, ready: true, ready_for_reads: true))

    expect(done(move)).to eq(%i[copy_new])
  end

  it "has no step left once dashboards read from ClickHouse" do
    move = described_class.new(mode: "read_preferred", check: check(healthy: true, ready: true, ready_for_reads: true))

    expect(move).to have_attributes(finished?: true, done_count: 5, current_step: nil)
  end
end
