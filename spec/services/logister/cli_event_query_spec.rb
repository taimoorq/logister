# frozen_string_literal: true

require "rails_helper"

RSpec.describe Logister::CliEventQuery do
  describe ".high_water" do
    let(:user) { create(:user) }
    let(:project) { create(:project, user:) }
    let(:api_key) { create(:api_key, project:, user:) }
    let(:now) { Time.zone.local(2026, 8, 9, 12, 0, 0) }
    let(:range) { (now - 60.days)...now }

    around { |example| travel_to(now) { example.run } }

    def event(*traits, occurred, ingested: occurred, **attributes)
      create(:ingest_event, *traits, project:, api_key:, occurred_at: occurred, created_at: ingested, **attributes)
    end

    def in_range(scope = project.ingest_events)
      scope.where(occurred_at: range)
    end

    # The single query this method replaced. It gives the right answer, so
    # the two must always agree.
    def direct(scope)
      scope.reorder(created_at: :desc, uuid: :desc).pick(:created_at, :uuid)
    end

    def statements
      captured = []
      subscriber = ActiveSupport::Notifications.subscribe("sql.active_record") do |*, payload|
        captured << payload[:sql] if payload[:sql].include?("ingest_events") && payload[:name] != "SCHEMA"
      end
      yield
      captured
    ensure
      ActiveSupport::Notifications.unsubscribe(subscriber)
    end

    it "is nil when nothing is in scope" do
      event(now - 61.days)
      create(:ingest_event, occurred_at: now - 1.hour)

      expect(described_class.high_water(in_range)).to be_nil
    end

    it "is the last event ingested when events arrive in the order they occurred" do
      event(now - 2.hours)
      newest = event(now - 1.hour)

      expect(described_class.high_water(in_range)).to eq([ newest.created_at, newest.uuid ])
    end

    it "is a late arrival, not the event that occurred most recently" do
      event(now - 1.hour)
      late = event(now - 40.days, ingested: now - 5.minutes)

      expect(described_class.high_water(in_range)).to eq([ late.created_at, late.uuid ])
    end

    it "breaks equal ingestion times by UUID" do
      tied = Array.new(4) { |index| event(now - (index + 1).days, ingested: now - 1.hour) }

      expect(described_class.high_water(in_range)).to eq([ now - 1.hour, tied.map(&:uuid).max ])
    end

    it "ignores later events that the scope filters out" do
      match = event(now - 3.days, level: "error")
      event(:metric, now - 1.hour)
      event(:log, now - 2.hours, ingested: now - 1.minute, level: "warn")
      event(now - 61.days, ingested: now, level: "error")

      expect(described_class.high_water(in_range.where(level: "error"))).to eq([ match.created_at, match.uuid ])
    end

    it "agrees with the direct query for any mix of event times and filters" do
      random = Random.new(20_261_218)
      120.times do
        occurred = now - random.rand(70 * 24 * 60).minutes
        ingested = random.rand(4).zero? ? occurred + random.rand(30 * 24 * 60).minutes : occurred + random.rand(3).seconds
        traits = [ [], [ :metric ], [ :metric ], [ :metric ], [ :transaction ], [ :log ] ].sample(random:)
        event(*traits, occurred, ingested:, level: %w[info info info warn error].sample(random:))
      end

      scopes = [
        in_range,
        in_range.where(level: "error"),
        in_range.where(level: %w[error warn]),
        in_range.where(event_type: :error),
        in_range.where(event_type: %i[log transaction], level: "warn"),
        in_range.where(level: "fatal"),
        project.ingest_events.where(occurred_at: (now - 30.days)...(now - 20.days)),
        project.ingest_events.where(occurred_at: (now - 1.day)...now, event_type: :error)
      ]

      scopes.each do |scope|
        expect(described_class.high_water(scope)).to eq(direct(scope))
      end
    end

    it "never orders the filtered events by ingestion time without the planning fence" do
      event(now - 1.hour, level: "error")
      event(:metric, now - 1.minute)

      issued = statements { described_class.high_water(in_range.where(level: "error")) }

      expect(issued.length).to eq(2)
      expect(issued.first).to end_with('ORDER BY "ingest_events"."occurred_at" DESC LIMIT 1')
      expect(issued.last).to match(/FROM \(SELECT .* OFFSET 0\) ingest_events ORDER BY "ingest_events"."created_at" DESC, "ingest_events"."uuid" DESC LIMIT 1\z/)
    end

    it "sends literal values so PostgreSQL plans each lookup for its own range" do
      event(now - 1.hour, level: "error")

      issued = statements { described_class.high_water(in_range.where(level: "error")) }

      expect(issued).to all(satisfy { |sql| !sql.match?(/\$\d/) })
      expect(issued.last).to include("'2026-08-09 11:00:00'")
    end

    it "issues one lookup when nothing matches" do
      event(:metric, now - 1.minute)

      issued = statements { described_class.high_water(in_range.where(level: "error")) }

      expect(issued.length).to eq(1)
    end
  end
end
