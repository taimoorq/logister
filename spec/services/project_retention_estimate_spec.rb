# frozen_string_literal: true

require "rails_helper"

RSpec.describe ProjectRetentionEstimate do
  # 20:00 UTC, so the next daily sweep is 02:00 UTC the following day.
  let(:now) { Time.utc(2026, 12, 30, 20, 0, 0) }
  let(:next_cleanup) { Time.utc(2026, 12, 31, 2, 0, 0) }
  let(:project) { create(:project) }
  let(:api_key) { create(:api_key, project: project, user: project.user) }

  def estimate(kind:, days:, **options)
    described_class.new(project: project, kind: kind, days: days, now: now, **options)
  end

  def days_before_cleanup(days)
    next_cleanup - days.days
  end

  def insert_spans(times)
    TraceSpan.insert_all!(times.each_with_index.map do |started_at, index|
      {
        project_id: project.id, api_key_id: api_key.id, uuid: SecureRandom.uuid, trace_id: "trace-#{index}",
        span_id: "span-#{index}", name: "work #{index}", kind: "internal", status: "ok", duration_ms: 1,
        started_at: started_at, ended_at: started_at + 1, context: {}, created_at: started_at, updated_at: started_at
      }
    end)
  end

  describe "the schedule" do
    it "names the next daily sweep and the cutoff it will use" do
      result = estimate(kind: :events, days: 14)

      expect(result.next_cleanup_at).to eq(next_cleanup)
      expect(result.cutoff_at).to eq(next_cleanup - 14.days)
    end

    it "moves to the following day once today's sweep has started" do
      result = described_class.new(project: project, kind: :events, days: 14, now: Time.utc(2026, 12, 31, 2, 0, 0))

      expect(result.next_cleanup_at).to eq(Time.utc(2027, 1, 1, 2, 0, 0))
    end
  end

  describe "events" do
    it "removes nothing from an empty project" do
      expect(estimate(kind: :events, days: 7)).to have_attributes(count: 0, exact?: true, removes: :events)
    end

    it "counts logs, metrics, transactions and check-ins older than the cutoff at the next cleanup" do
      old = [ days_before_cleanup(14) - 1.minute, days_before_cleanup(20), days_before_cleanup(40) ]
      insert_events(project:, api_key:, times: old, event_type: :log)
      insert_events(project:, api_key:, times: [ days_before_cleanup(15) ], event_type: :metric, level: "info")
      insert_events(project:, api_key:, times: [ days_before_cleanup(14) + 1.minute, now ], event_type: :log)

      expect(estimate(kind: :events, days: 14)).to have_attributes(count: 4, exact?: true)
      expect(estimate(kind: :events, days: 30)).to have_attributes(count: 1, exact?: true)
    end

    it "leaves error events and events that belong to an issue to the closed-error setting" do
      group = create(:error_group, project: project)
      insert_events(project:, api_key:, times: [ days_before_cleanup(40) ], event_type: :error)
      attached = insert_events(project:, api_key:, times: [ days_before_cleanup(41) ], event_type: :log)
      IngestEvent.where(id: attached).update_all(error_group_id: group.id)

      expect(estimate(kind: :events, days: 7).count).to eq(0)
    end

    it "does not count another project's events" do
      other = create(:project)
      other_key = create(:api_key, project: other, user: other.user)
      insert_events(project: other, api_key: other_key, times: [ days_before_cleanup(40) ], event_type: :log)

      expect(estimate(kind: :events, days: 7).count).to eq(0)
    end

    it "switches to an estimate above the count limit without counting every row" do
      insert_events(project:, api_key:, times: Array.new(12) { |index| days_before_cleanup(30 + index) }, event_type: :log)

      result = estimate(kind: :events, days: 14, count_limit: 5)
      queries = capture_sql { result.count }

      expect(result).to have_attributes(exact?: false, approximate?: true)
      expect(result.count).to be >= 5
      expect(queries.size).to eq(2)
      expect(queries.grep(/COUNT\(\*\)/)).to all(match(/LIMIT/))
    end

    it "runs one query for a small project and none again on a second read" do
      insert_events(project:, api_key:, times: [ days_before_cleanup(40) ], event_type: :log)
      result = estimate(kind: :events, days: 14, policy: ProjectRetentionPolicy.new)

      expect(capture_sql { result.count }.size).to eq(1)
      expect(capture_sql { result.count }).to be_empty
    end
  end

  describe "traces" do
    it "counts spans that started before the cutoff" do
      insert_spans([ days_before_cleanup(31), days_before_cleanup(15), days_before_cleanup(2) ])

      expect(estimate(kind: :traces, days: 14)).to have_attributes(count: 2, exact?: true, removes: :trace_spans)
      expect(estimate(kind: :traces, days: 30).count).to eq(1)
      expect(estimate(kind: "traces", days: "90").count).to eq(0)
    end
  end

  describe "closed errors" do
    before do
      create(:error_group, project: project, status: :resolved, last_seen_at: days_before_cleanup(40))
      create(:error_group, project: project, status: :ignored, last_seen_at: days_before_cleanup(35))
      create(:error_group, project: project, status: :archived, last_seen_at: days_before_cleanup(10))
      create(:error_group, project: project, status: :unresolved, last_seen_at: days_before_cleanup(90))
    end

    it "counts resolved, ignored and archived issues last seen before the cutoff, never open ones" do
      expect(estimate(kind: :closed_errors, days: 30)).to have_attributes(count: 2, exact?: true, removes: :issues)
      expect(estimate(kind: :closed_errors, days: 7).count).to eq(3)
    end

    it "removes nothing, without a query, when closed errors are kept forever" do
      result = estimate(kind: :closed_errors, days: nil, policy: ProjectRetentionPolicy.new)

      expect(capture_sql { expect(result.count).to eq(0) }).to be_empty
      expect(result).to have_attributes(forever?: true, cutoff_at: nil, exact?: true)
    end
  end

  describe "comparison with the saved policy" do
    it "uses the defaults when the project has no policy yet, without creating one" do
      result = estimate(kind: :events, days: 14)

      expect(result).to have_attributes(current_days: 30, change: :shorter, shorter?: true, archived_first?: false)
      expect(project.reload.retention_policy).to be_nil
    end

    it "reads the saved policy" do
      create(:project_retention_policy, project: project, hot_retention_days: 14, trace_retention_days: 7,
                                        error_retention_days: 90, archive_enabled: true, archive_before_delete: true)

      expect(estimate(kind: :events, days: 14)).to have_attributes(current_days: 14, change: :same, archived_first?: true)
      expect(estimate(kind: :traces, days: 30)).to have_attributes(current_days: 7, change: :longer, shorter?: false)
      expect(estimate(kind: :closed_errors, days: 30)).to have_attributes(current_days: 90, change: :shorter)
      expect(estimate(kind: :closed_errors, days: nil)).to have_attributes(current_days: 90, change: :longer)
    end

    it "treats a first limit on closed errors as shorter than forever" do
      expect(estimate(kind: :closed_errors, days: 365)).to have_attributes(current_days: nil, change: :shorter)
      expect(estimate(kind: :closed_errors, days: "")).to have_attributes(change: :same)
    end

    it "says rows are archived first only when deletion waits for a verified archive" do
      create(:project_retention_policy, project: project, archive_enabled: true, archive_before_delete: false)

      expect(estimate(kind: :events, days: 14).archived_first?).to be(false)
    end
  end

  describe "arguments" do
    it "rejects an unknown kind" do
      expect { estimate(kind: :archives, days: 14) }.to raise_error(ArgumentError, /Unknown retention kind/)
    end

    {
      "zero days" => 0,
      "more than the longest period" => ProjectRetentionPolicy::MAX_RETENTION_DAYS + 1,
      "a fraction" => "1.5",
      "words" => "forever"
    }.each do |name, days|
      it "rejects #{name}" do
        expect { estimate(kind: :events, days: days) }.to raise_error(ArgumentError, /whole number/)
      end
    end

    it "requires a number of days for events and traces" do
      expect { estimate(kind: :events, days: nil) }.to raise_error(ArgumentError, /need a number of days/)
      expect { estimate(kind: :traces, days: "") }.to raise_error(ArgumentError, /need a number of days/)
    end
  end
end
