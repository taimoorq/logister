# frozen_string_literal: true

require "rails_helper"

RSpec.describe InstanceConfiguration::ProjectRateLimitOverrides, type: :model do
  let(:admin) { users(:one) }
  let(:defaults) do
    {
      requests: Project.default_public_api_rate_limit_requests,
      period_seconds: Project.default_public_api_rate_limit_period_seconds,
      auth_failure_requests: Project.default_public_api_auth_failure_rate_limit_requests
    }
  end

  it "is empty when every project uses the instance default" do
    expect(described_class.all).to eq([])
    expect(described_class.count).to eq(0)
  end

  it "lists the projects with a limit of their own, by name, with the limits that apply" do
    projects(:one).update!(public_api_rate_limit_requests_override: 3_000)
    projects(:two).update!(public_api_rate_limit_period_seconds_override: 30, public_api_auth_failure_rate_limit_requests_override: 10)

    rows = described_class.all

    expect(rows.map(&:project)).to eq([ projects(:two), projects(:one) ])
    expect(rows.last).to have_attributes(
      requests: 3_000,
      period_seconds: defaults.fetch(:period_seconds),
      auth_failure_requests: defaults.fetch(:auth_failure_requests),
      own: [ :requests ],
      limit_words: described_class.limit_words(3_000, defaults.fetch(:period_seconds))
    )
    expect(rows.first).to have_attributes(
      requests: defaults.fetch(:requests),
      period_seconds: 30,
      auth_failure_requests: 10,
      own: %i[period_seconds auth_failure_requests]
    )
    expect(described_class.count).to eq(2)
  end

  it "keeps an archived project and leaves out one that is being deleted" do
    projects(:one).update!(public_api_rate_limit_requests_override: 3_000, archived_at: Time.current)
    projects(:two).update!(public_api_rate_limit_requests_override: 500)
    projects(:two).update_columns(purge_requested_at: Time.current)

    expect(described_class.all.map(&:project)).to eq([ projects(:one) ])
    expect(described_class.count).to eq(1)
  end

  it "has no one to name until a change is recorded" do
    projects(:one).update!(public_api_rate_limit_requests_override: 3_000)

    expect(described_class.all.first).to have_attributes(set_by: nil, set_at: nil)
  end

  it "names who last set a project's limit and when, once changes are recorded" do
    projects(:one).update!(public_api_rate_limit_requests_override: 2_000)
    travel_to(Time.zone.local(2026, 12, 1, 9, 0)) { described_class.record_change!(projects(:one), actor: users(:two)) }

    projects(:one).update!(public_api_rate_limit_requests_override: 3_000)
    set_at = Time.zone.local(2026, 12, 4, 10, 30)
    change = travel_to(set_at) { described_class.record_change!(projects(:one), actor: admin, request_id: "request-1") }

    expect(described_class.all.first).to have_attributes(requests: 3_000, set_by: admin, set_at: set_at)
    expect(change).to have_attributes(key: "project_rate_limit.#{projects(:one).id}", action: "updated", request_id: "request-1")
    expect(change.details).to eq("project_uuid" => projects(:one).uuid)
  end

  it "records a return to the default as a removal" do
    change = described_class.record_change!(projects(:one), actor: admin)

    expect(change.action).to eq("removed")
    expect(described_class.all).to eq([])
  end

  {
    [ 1_200, 60 ] => "1,200 a minute",
    [ 20, 1 ] => "20 a second",
    [ 50_000, 3_600 ] => "50,000 an hour",
    [ 500, 30 ] => "500 every 30 seconds"
  }.each do |(requests, period_seconds), words|
    it "puts #{requests} requests in #{period_seconds} seconds as \"#{words}\"" do
      expect(described_class.limit_words(requests, period_seconds)).to eq(words)
    end
  end
end
