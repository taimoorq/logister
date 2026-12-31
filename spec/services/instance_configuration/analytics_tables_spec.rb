# frozen_string_literal: true

require "rails_helper"

RSpec.describe InstanceConfiguration::AnalyticsTables, type: :model do
  include_context "clean instance environment"

  before { allow(InstanceConfiguration::Runtime).to receive(:apply!) }

  let(:latest) { InstanceSettingChange.where(key: described_class::HISTORY_KEY).last }

  it "prepares the tables even before ClickHouse is used, and records what it did" do
    expect(Logister::ClickhouseSchemaRepairer).to receive(:call).with(client: an_object_having_attributes(enabled?: true))
      .and_return({ loaded_statements: 8, repaired_columns: [ "events.a" ], rebuilt_views: [], schema: { ready: true } })

    expect(described_class.prepare!(actor: users(:one))).to be(true)
    expect(latest).to have_attributes(action: "schema_repaired", actor: users(:one))
    expect(latest.details).to include("loaded_statements" => 8, "repaired_columns" => [ "events.a" ])
  end

  it "signs in with the account for changing tables, or the usual one where there is none" do
    runtime = Rails.configuration.x.logister.dup.merge!(clickhouse_username: "app", clickhouse_password: "app-secret")
    allow(Rails.configuration.x).to receive(:logister).and_return(runtime)
    allow(Logister::ClickhouseSchemaRepairer).to receive(:call).and_return({ loaded_statements: 8 })
    accounts = []
    allow(Logister::ClickhouseClient).to receive(:new).and_wrap_original do |original, **options|
      accounts << options[:config].values_at(:clickhouse_username, :clickhouse_password)
      original.call(**options)
    end

    described_class.prepare!(actor: users(:one))
    allow(InstanceConfiguration).to receive(:value).and_call_original
    allow(InstanceConfiguration).to receive(:value).with("clickhouse.migration_username").and_return("tables")
    allow(InstanceConfiguration).to receive(:value).with("clickhouse.migration_password").and_return("tables-secret")
    described_class.prepare!(actor: users(:one))

    expect(accounts).to eq([ %w[app app-secret], %w[tables tables-secret] ])
    expect(runtime).to include(clickhouse_username: "app", clickhouse_password: "app-secret")
  end

  it "answers false when that fails and keeps the server's own words out of the history" do
    allow(Logister::ClickhouseSchemaRepairer).to receive(:call).and_raise(Logister::ClickhouseClient::Error, "password for user default at db.internal")

    expect(described_class.prepare!(actor: users(:one))).to be(false)
    expect(latest).to have_attributes(action: "schema_repair_failed")
    expect(latest.details.to_json).not_to include("db.internal")
  end
end
