# frozen_string_literal: true

require "rails_helper"

# Pins what the CLI event list returns for searches whose matches are rare
# next to the project's other events: the records, their order, the page
# cursors, and the follow cursor.
RSpec.describe "Api::V1::Cli event search", type: :request do
  let(:user) { create(:user) }
  let(:project) { create(:project, user:, name: "Checkout", slug: "checkout") }
  let(:api_key) { create(:api_key, project:, user:) }
  let(:token) do
    create(
      :cli_access_token,
      user:,
      all_projects: false,
      allowed_project_ids: [ project.id ],
      scopes: CliAccessToken::READ_SCOPES
    )
  end
  let(:headers) { { "Authorization" => "Bearer #{token.plain_token}" } }
  let(:now) { Time.zone.local(2026, 8, 9, 12, 0, 0) }

  around { |example| travel_to(now) { example.run } }

  def event(*traits, occurred, ingested: occurred, **attributes)
    create(:ingest_event, *traits, project:, api_key:, occurred_at: occurred, created_at: ingested, **attributes)
  end

  def list(**params)
    get "/api/v1/cli/projects/#{project.uuid}/events", params:, headers: headers
    expect(response).to have_http_status(:ok)
    response.parsed_body
  end

  def newest_first(events)
    events.sort_by { |record| [ record.occurred_at, record.uuid ] }.reverse.map(&:uuid)
  end

  # The position a cursor encodes, read without repeating how the controller
  # canonicalizes filters.
  def cursor_position(cursor)
    payload = Rails.application.message_verifier(:logister_cli_cursor).verified(cursor, purpose: Logister::CliCursor::PURPOSE)
    [ Time.zone.iso8601(payload.fetch("timestamp")), payload.fetch("uuid") ]
  end

  def last_ingested(events)
    record = events.max_by { |candidate| [ candidate.created_at, candidate.uuid ] }
    [ record.created_at, record.uuid ]
  end

  describe "level without a type" do
    it "returns only that level across event types, newest first, and follows from the last one ingested" do
      12.times { |index| event(:metric, now - (index + 1).minutes) }
      matches = [
        event(now - 3.hours, level: "error"),
        event(:log, now - 2.hours, level: "error"),
        event(:transaction, now - 5.hours, level: "error")
      ]
      event(now - 25.hours, level: "error")
      event(:log, now - 1.hour, level: "warn")
      other_project = create(:project, user:)
      create(:ingest_event, project: other_project, occurred_at: now - 1.hour, level: "error")

      body = list(level: "error", limit: 3)

      expect(body.fetch("items").pluck("uuid")).to eq(newest_first(matches))
      expect(body.fetch("items").pluck("level").uniq).to eq([ "error" ])
      expect(body["next_cursor"]).to be_nil
      expect(cursor_position(body.fetch("poll_cursor"))).to eq(last_ingested(matches))
    end

    it "returns nothing and a follow cursor at the start of the range when no event has that level" do
      20.times { |index| event(:metric, now - (index + 1).minutes) }
      event(now - 25.hours, level: "error")

      body = list(level: "error", limit: 3)

      expect(body.fetch("items")).to eq([])
      expect(body["next_cursor"]).to be_nil
      expect(cursor_position(body.fetch("poll_cursor"))).to eq([ now - 24.hours, Api::V1::Cli::EventsController::ZERO_UUID ])

      arrived = event(now - 10.minutes, ingested: now, level: "error")
      followed = list(level: "error", limit: 3, after_cursor: body.fetch("poll_cursor"))

      expect(followed.fetch("items").pluck("uuid")).to eq([ arrived.uuid ])
    end

    it "accepts several levels" do
      matches = [
        event(now - 3.hours, level: "error"),
        event(:log, now - 2.hours, level: "fatal")
      ]
      event(:log, now - 1.hour, level: "warn")
      event(:metric, now - 30.minutes)

      body = list(level: "error,fatal")

      expect(body.fetch("items").pluck("uuid")).to eq(newest_first(matches))
      expect(cursor_position(body.fetch("poll_cursor"))).to eq(last_ingested(matches))
    end
  end

  describe "type over a long range" do
    it "returns the type from every month in range and follows from a late arrival" do
      this_month = event(now - 1.day)
      last_month = event(now - 20.days)
      late = event(now - 45.days, ingested: now - 1.hour)
      event(now - 61.days)
      15.times { |index| event(:metric, now - (index * 4).days - 1.minute) }
      event(:transaction, now - 2.days)

      body = list(type: "error", since: "60d", limit: 100)

      expect(body.fetch("items").pluck("uuid")).to eq([ this_month, last_month, late ].map(&:uuid))
      expect(body["next_cursor"]).to be_nil
      expect(cursor_position(body.fetch("poll_cursor"))).to eq([ late.created_at, late.uuid ])
    end

    it "breaks equal ingestion times by UUID in the follow cursor" do
      matches = Array.new(3) { |index| event(now - (index + 2).days, ingested: now - 1.hour) }
      event(:metric, now - 1.minute)

      body = list(type: "error", since: "30d")

      expect(cursor_position(body.fetch("poll_cursor"))).to eq([ now - 1.hour, matches.map(&:uuid).max ])
    end
  end

  describe "paging" do
    it "walks every match once in order, with one follow cursor for all pages" do
      matches = [
        event(now - 1.day),
        event(now - 3.days),
        event(now - 3.days),
        event(now - 3.days),
        event(now - 40.days),
        event(now - 41.days, ingested: now - 2.hours),
        event(now - 50.days)
      ]
      30.times { |index| event(:metric, now - (index * 2).days - 1.minute) }
      params = { type: "error", since: "60d", limit: 2 }

      pages = []
      cursor = nil
      loop do
        pages << list(**params, **{ cursor: }.compact)
        cursor = pages.last["next_cursor"]
        break if cursor.nil?
      end

      expect(pages.map { |page| page.fetch("items").length }).to eq([ 2, 2, 2, 1 ])
      expect(pages.flat_map { |page| page.fetch("items").pluck("uuid") }).to eq(newest_first(matches))
      expect(pages.map { |page| cursor_position(page.fetch("poll_cursor")) }.uniq).to eq([ last_ingested(matches) ])
    end

    it "points the page cursor at the last item returned" do
      matches = Array.new(3) { |index| event(now - (index + 1).hours, level: "error") }
      5.times { |index| event(:metric, now - (index + 1).minutes) }

      body = list(level: "error", limit: 2)

      expect(cursor_position(body.fetch("next_cursor"))).to eq([ matches[1].occurred_at, matches[1].uuid ])
    end
  end
end
