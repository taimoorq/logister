# frozen_string_literal: true

require "rails_helper"

RSpec.describe UserDeletionSummary do
  let(:admin) { create(:user) }
  let(:user) { create(:user, email: "sam@example.com") }
  let(:other_owner) { create(:user) }
  let(:shared) { create(:project, user: other_owner, name: "Harbor API") }

  def summary(**options)
    described_class.new(user: user, acting_user: admin, **options)
  end

  def own_project(name, issues: 0, events: 0, spans: 0)
    project = create(:project, user: user, name: name)
    key = create(:api_key, project: project, user: user)
    create_list(:error_group, issues, project: project)
    insert_events(project:, api_key: key, times: Array.new(events) { |index| (index + 1).minutes.ago }, event_type: :log)
    now = Time.current
    TraceSpan.insert_all!(Array.new(spans) do |index|
      {
        project_id: project.id, api_key_id: key.id, uuid: SecureRandom.uuid, trace_id: "trace-#{index}",
        span_id: "span-#{index}", name: "work #{index}", kind: "internal", status: "ok", duration_ms: 1,
        started_at: now, ended_at: now + 1, context: {}, created_at: now, updated_at: now
      }
    end) if spans.positive?
    project
  end

  describe "someone who has nothing" do
    it "reports empty lists and zeros, and asks for nothing to be typed" do
      expect(summary).to have_attributes(
        owned_projects: [],
        owned_projects_count: 0,
        owned_issues_count: 0,
        shared_projects: [],
        open_assigned_issues_count: 0,
        cli_sessions_count: 0,
        api_keys_count: 0,
        api_keys_in_shared_projects_count: 0,
        active_api_keys_in_shared_projects_count: 0,
        deletes_projects_first?: false,
        blocked_reason: nil,
        deletable?: true,
        confirmation_phrase: nil
      )
      expect(summary.owned_events).to have_attributes(count: 0, exact?: true)
      expect(summary.owned_traces).to have_attributes(count: 0, exact?: true)
      expect(summary.confirmed_by?(nil)).to be(true)
    end
  end

  describe "someone with access to other people's projects" do
    before do
      create(:project_membership, project: shared, user: user, role: :viewer)
      docs = create(:project, user: other_owner, name: "atlas docs")
      create(:project_membership, project: docs, user: user, role: :admin)
      create_list(:error_group, 4, project: shared, assignee: user, assigned_by: other_owner)
      create(:error_group, project: shared, status: :resolved, assignee: user, assigned_by: other_owner)
      create(:error_group, project: shared, assignee: other_owner, assigned_by: other_owner)
    end

    it "lists the shared projects by name with the role" do
      expect(summary.shared_projects.map { |project| [ project.project.name, project.role, project.role_label ] })
        .to eq([ [ "atlas docs", "admin", "Admin" ], [ "Harbor API", "viewer", "Member" ] ])
    end

    it "counts the open issues that go back to unassigned" do
      expect(summary.open_assigned_issues_count).to eq(4)
    end

    it "counts working command line sessions only" do
      create(:cli_access_token, user: user)
      create(:cli_access_token, user: user)
      create(:cli_access_token, user: user, revoked_at: Time.current)
      create(:cli_access_token, user: other_owner)

      expect(summary.cli_sessions_count).to eq(2)
    end

    it "counts API keys held in projects someone else owns, and which of them still work" do
      create(:api_key, project: shared, user: user)
      create(:api_key, :revoked, project: shared, user: user)
      create(:api_key, project: shared, user: other_owner)

      expect(summary).to have_attributes(api_keys_count: 2, api_keys_in_shared_projects_count: 2, active_api_keys_in_shared_projects_count: 1)
    end
  end

  describe "someone who owns projects" do
    before do
      own_project("Harbor Web", issues: 3, events: 5, spans: 2)
      own_project("Harbor Docs", issues: 1, events: 2)
      own_project("Atlas")
    end

    it "lists the owned projects by name with their issue counts and totals" do
      expect(summary.owned_projects.map { |owned| [ owned.project.name, owned.issues_count ] })
        .to eq([ [ "Atlas", 0 ], [ "Harbor Docs", 1 ], [ "Harbor Web", 3 ] ])
      expect(summary).to have_attributes(owned_projects_count: 3, owned_issues_count: 4)
      expect(summary.owned_events).to have_attributes(count: 7, exact?: true)
      expect(summary.owned_traces).to have_attributes(count: 2, exact?: true)
      expect(summary.owned_events_and_traces).to have_attributes(count: 9, exact?: true)
    end

    it "says the projects go first and asks for the phrase to be typed" do
      expect(summary).to have_attributes(deletes_projects_first?: true, confirmation_phrase: "delete 3 projects")
      expect(summary.confirmed_by?(" Delete 3 projects ")).to be(true)
      expect(summary.confirmed_by?("delete 2 projects")).to be(false)
      expect(summary.confirmed_by?("")).to be(false)
    end

    it "does not count issues assigned inside the owned projects as going back to unassigned" do
      create(:error_group, project: user.projects.first, assignee: user, assigned_by: user)
      create(:project_membership, project: shared, user: user)
      create(:error_group, project: shared, assignee: user, assigned_by: other_owner)

      expect(summary.open_assigned_issues_count).to eq(1)
    end

    it "keeps keys in the owned projects out of the shared-project count" do
      create(:api_key, project: shared, user: user)

      expect(summary).to have_attributes(api_keys_count: 4, api_keys_in_shared_projects_count: 1, active_api_keys_in_shared_projects_count: 1)
    end

    it "estimates events and traces past the count limit instead of counting every row" do
      large = summary(count_limit: 4)
      large.owned_projects

      queries = capture_sql { large.owned_events }

      expect(large.owned_events).to have_attributes(exact?: false)
      expect(large.owned_events.count).to be >= 4
      expect(queries.grep(/COUNT\(\*\)/)).to all(match(/LIMIT/))
    end

    it "singularises the phrase for one project" do
      user.projects.where.not(name: "Atlas").find_each { |project| project.update_columns(user_id: other_owner.id) }

      expect(summary.confirmation_phrase).to eq("delete 1 project")
    end
  end

  describe "query count" do
    def readers(subject)
      subject.owned_projects
      subject.owned_issues_count
      subject.owned_events
      subject.owned_traces
      subject.shared_projects
      subject.open_assigned_issues_count
      subject.cli_sessions_count
      subject.api_keys_count
      subject.api_keys_in_shared_projects_count
      subject.active_api_keys_in_shared_projects_count
      subject.blocked_reason
      subject.confirmation_phrase
    end

    it "stays the same from one owned project to many" do
      admin
      own_project("One", issues: 1, events: 1, spans: 1)
      create(:project_membership, project: shared, user: user)
      one = capture_sql { readers(summary) }.size

      6.times { |index| own_project("More #{index}", issues: 2, events: 3, spans: 1) }
      3.times { create(:project_membership, project: create(:project, user: other_owner), user: user) }
      many = capture_sql { readers(summary) }.size

      expect(many).to eq(one)
      expect(one).to be <= 20
    end

    it "runs nothing again on a second read" do
      own_project("One", issues: 1, events: 1)
      subject = summary
      readers(subject)

      expect(capture_sql { readers(subject) }).to be_empty
    end
  end

  describe "rules that block deletion" do
    it "blocks deleting your own account first" do
      Installation.current.update!(claimed_by_user: user, claimed_at: Time.current)

      own = described_class.new(user: user, acting_user: user)

      expect(own).to have_attributes(own_account?: true, blocked_reason: :own_account, deletable?: false)
    end

    it "blocks the person who claimed the installation" do
      Installation.current.update!(claimed_by_user: user, claimed_at: Time.current)

      expect(summary).to have_attributes(claimed_installation?: true, blocked_reason: :claimed_installation)
    end

    it "does not treat another person's claim as a block" do
      Installation.current.update!(claimed_by_user: other_owner, claimed_at: Time.current)

      expect(summary).to have_attributes(claimed_installation?: false, blocked_reason: nil)
    end

    {
      github_installations: proc { create(:github_installation, installed_by: user) },
      github_links: proc { create(:project_github_installation, project: shared, linked_by: user) },
      symbol_files: proc do
        create(:apple_symbol_artifact, project: create(:project, :ios, user: other_owner), uploaded_by: user)
      end,
      mapping_files: proc do
        create(:android_mapping_file, project: create(:project, :android, user: other_owner), uploaded_by: user)
      end,
      issue_links: proc { create(:error_group_external_link, project: shared, created_by: user) }
    }.each do |kind, record|
      it "blocks while #{kind.to_s.humanize.downcase} still name the person" do
        instance_exec(&record)

        expect(summary).to have_attributes(
          referencing_record_kinds: [ kind ],
          blocked_reason: :referenced_records,
          deletable?: false
        )
      end
    end

    it "blocks while an evidence download or an installation check names the person" do
      create(:project_membership, project: shared, user: user, role: :admin)
      event = create(:ingest_event, project: shared)
      EvidenceAccessAudit.create!(
        project: shared, user: user, ingest_event_uuid: event.uuid, ingest_event_occurred_at: event.occurred_at,
        action: "download_unredacted_stored_evidence", reason: "Checking a customer report"
      )
      Installation.current.installation_steps.create!(key: "email", status: "verified", last_verified_by_user: user)

      expect(summary.referencing_record_kinds).to eq(%i[evidence_downloads installation_checks])
    end

    it "ignores records inside projects the person owns, which are deleted first" do
      own = create(:project, :ios, user: user)
      create(:apple_symbol_artifact, project: own, uploaded_by: user)
      create(:project_github_installation, project: own, linked_by: user)

      expect(summary).to have_attributes(referencing_record_kinds: [], blocked_reason: nil, deletes_projects_first?: true)
    end

    it "agrees with the database about what stops the account being deleted" do
      create(:github_installation, installed_by: user)

      expect(summary.blocked_reason).to eq(:referenced_records)
      expect { user.destroy! }.to raise_error(ActiveRecord::InvalidForeignKey)
    end
  end
end
