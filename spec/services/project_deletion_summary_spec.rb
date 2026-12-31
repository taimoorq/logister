# frozen_string_literal: true

require "rails_helper"

RSpec.describe ProjectDeletionSummary do
  let(:owner) { create(:user) }
  let(:project) { create(:project, user: owner, name: "Harbor API", slug: "harbor-api") }
  let(:api_key) { create(:api_key, project: project, user: owner) }

  def summary(**options)
    described_class.new(project: project, **options)
  end

  def insert_spans(count)
    now = Time.current
    TraceSpan.insert_all!(Array.new(count) do |index|
      {
        project_id: project.id, api_key_id: api_key.id, uuid: SecureRandom.uuid, trace_id: "trace-#{index}",
        span_id: "span-#{index}", name: "work #{index}", kind: "internal", status: "ok", duration_ms: 1,
        started_at: now, ended_at: now + 1, context: {}, created_at: now, updated_at: now
      }
    end)
  end

  it "describes an empty project with zeros" do
    expect(summary).to have_attributes(
      active_api_keys_count: 0,
      issues_count: 0,
      archives_count: 0,
      links_count: 0,
      people_count: 1,
      github_accounts: []
    )
    expect(summary.events).to have_attributes(count: 0, exact?: true)
    expect(summary.traces).to have_attributes(count: 0, exact?: true)
    expect(summary.events_and_traces).to have_attributes(count: 0, exact?: true)
  end

  it "counts what stops, what is deleted and what stays for a project in use" do
    create(:api_key, project: project, user: owner)
    create(:api_key, :revoked, project: project, user: owner)
    create(:project_membership, project: project, user: create(:user))
    create(:error_group, project: project, status: :unresolved)
    create(:error_group, project: project, status: :resolved)
    insert_events(project:, api_key:, times: [ 3.days.ago, 2.days.ago, 1.day.ago ], event_type: :log)
    insert_events(project:, api_key:, times: [ 1.hour.ago ], event_type: :error)
    insert_spans(2)
    create(:telemetry_archive, project: project)
    create(:telemetry_archive, project: project, status: "restored")
    create(:telemetry_archive, project: project, status: "failed")
    create(:telemetry_archive, project: project, dry_run: true)
    web = create(:project, user: owner, name: "Harbor Web")
    docs = create(:project, user: owner, name: "Harbor Docs")
    pairs = [ { "source" => "production", "target" => "production" } ]
    ProjectLink.create!(source_project: web, target_project: project, environment_pairs: pairs)
    ProjectLink.create!(source_project: project, target_project: docs, environment_pairs: pairs)
    ProjectLink.create!(source_project: web, target_project: docs, environment_pairs: pairs)
    installation = create(:github_installation, account_login: "example-org")
    create(:project_github_installation, project: project, github_installation: installation)

    expect(summary).to have_attributes(
      active_api_keys_count: 2,
      issues_count: 2,
      archives_count: 2,
      links_count: 2,
      people_count: 2,
      github_accounts: [ "example-org" ]
    )
    expect(summary.events).to have_attributes(count: 4, exact?: true)
    expect(summary.traces).to have_attributes(count: 2, exact?: true)
    expect(summary.events_and_traces).to have_attributes(count: 6, exact?: true)
  end

  it "leaves out another project's data" do
    other = create(:project, user: owner)
    other_key = create(:api_key, project: other, user: owner)
    create(:error_group, project: other)
    insert_events(project: other, api_key: other_key, times: [ 1.hour.ago ], event_type: :log)
    create(:telemetry_archive, project: other)

    expect(summary).to have_attributes(active_api_keys_count: 0, issues_count: 0, archives_count: 0)
    expect(summary.events.count).to eq(0)
  end

  it "estimates events and traces past the count limit instead of counting every row" do
    insert_events(project:, api_key:, times: Array.new(9) { |index| (index + 1).minutes.ago }, event_type: :log)
    insert_spans(9)
    large = summary(count_limit: 4)

    queries = capture_sql { large.events_and_traces }

    expect(large.events).to have_attributes(exact?: false)
    expect(large.traces).to have_attributes(exact?: false)
    expect(large.events_and_traces).to have_attributes(approximate?: true)
    expect(large.events_and_traces.count).to be >= 8
    expect(queries.size).to eq(4)
    expect(queries.grep(/COUNT\(\*\)/)).to all(match(/LIMIT/))
  end

  it "uses one query per number and remembers each" do
    create(:error_group, project: project)
    readers = %i[active_api_keys_count issues_count events traces archives_count links_count people_count github_accounts]
    subject = summary

    expect(capture_sql { readers.each { |reader| subject.public_send(reader) } }.size).to eq(readers.size)
    expect(capture_sql { readers.each { |reader| subject.public_send(reader) } }).to be_empty
  end

  it "asks for the slug and accepts it with stray spaces only" do
    expect(summary.confirmation_phrase).to eq("harbor-api")
    expect(summary.confirmed_by?(" harbor-api ")).to be(true)
    expect(summary.confirmed_by?("Harbor API")).to be(false)
    expect(summary.confirmed_by?(nil)).to be(false)
  end

  it "knows when archiving is no longer an alternative and when deletion has begun" do
    expect(summary).to have_attributes(archivable?: true, deletion_requested?: false)

    project.update!(archived_at: Time.current, purge_requested_at: Time.current)

    expect(summary).to have_attributes(archivable?: false, deletion_requested?: true)
  end
end
