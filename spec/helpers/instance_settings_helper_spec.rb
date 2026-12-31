# frozen_string_literal: true

require "rails_helper"

RSpec.describe InstanceSettingsHelper, type: :helper do
  it "offers every SES region, and keeps one it doesn't know" do
    values = helper.ses_region_options("us-east-1").map(&:last)

    expect(values).to include("us-east-1", "eu-west-1")
    expect(helper.ses_region_options("moon-west-1").map(&:last)).to include("moon-west-1")
    expect(values).not_to include("moon-west-1")
  end

  it "gives the two commands that copy the last 7 days" do
    travel_to Time.zone.local(2026, 12, 30, 12) do
      commands = helper.clickhouse_backfill_commands.to_h

      expect(commands.keys).to eq(%w[Events Traces])
      expect(commands.values).to all(include("SOURCE_COMPLETE_FROM=2026-12-23", "CONFIRM=backfill"))
    end
  end
end
