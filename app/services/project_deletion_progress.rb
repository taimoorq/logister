# frozen_string_literal: true

# What the "Harbor API is being deleted" page says about a purge: one line per
# stage and, when a stage stops, which one and what the server reported. The
# project's own row goes partway through, so everything here comes from the
# purge's record.
class ProjectDeletionProgress
  # state is :done, :current, :paused or :upcoming.
  Stage = Data.define(:key, :state, :text)

  WORDS = {
    "archives" => {
      upcoming: "Remove archives from storage",
      current: "Removing archives from storage",
      paused: "Removing archives from storage stopped",
      paused_because: "removing archives from storage"
    },
    "clickhouse" => {
      upcoming: "Remove analytics data",
      current: "Removing analytics data",
      paused: "Removing analytics data stopped",
      paused_because: "removing analytics data"
    },
    "postgresql" => {
      upcoming: "Remove issues, events and traces",
      current: "Removing issues, events and traces",
      paused: "Removing issues, events and traces stopped",
      paused_because: "removing issues, events and traces"
    },
    "redis" => {
      upcoming: "Clear cached data",
      current: "Clearing cached data",
      paused: "Clearing cached data stopped",
      paused_because: "clearing cached data"
    }
  }.freeze

  attr_reader :purge

  delegate :project_name, :requested_by, :requested_at, to: :purge

  def initialize(purge:)
    @purge = purge
  end

  def finished?
    purge.completed?
  end

  # Stopped until someone continues it. A stage that only waits for a set time
  # carries on by itself, so it is not paused.
  def paused?
    purge.status == "failed" || (purge.awaiting_external? && !waiting_by_itself?)
  end

  def stages
    [ Stage.new(key: "tombstone", state: :done, text: "Stopped accepting data") ] +
      steps.map { |step| Stage.new(key: step.store_name, state: state_of(step), text: text_for(step)) }
  end

  # "removing archives from storage"
  def paused_while
    WORDS.dig(stopped_step&.store_name, :paused_because) if paused?
  end

  # What the server said, for the people who run it.
  def reported_reason
    return unless paused?

    stopped_step&.last_error_message.presence || stopped_step&.result.to_h["reason"].presence || purge.last_error_message.presence
  end

  private

  def steps
    @steps ||= purge.steps.to_a
  end

  def stopped_step
    steps.find { |step| !step.terminal? }
  end

  def waiting_by_itself?
    stopped_step&.result.to_h["retry_at"].present?
  end

  def state_of(step)
    return :done if step.terminal?
    return :upcoming unless step == stopped_step

    paused? ? :paused : :current
  end

  def text_for(step)
    return done_text(step) if step.terminal?

    WORDS.fetch(step.store_name).fetch(state_of(step))
  end

  def done_text(step)
    case step.store_name
    when "archives"
      files = step.result.to_h["objects"].to_i
      files.zero? ? "No archives to remove" : "Removed #{delimited(files)} #{'file'.pluralize(files)} from archive storage"
    when "clickhouse"
      step.status == "skipped" ? "No analytics data to remove" : "Removed analytics data"
    when "postgresql"
      rows = step.result.to_h.values_at("deleted_ingest_events", "deleted_trace_spans").sum(&:to_i)
      rows.zero? ? "Removed issues, events and traces" : "Removed all issues, and #{delimited(rows)} events and traces"
    else
      "Cleared cached data"
    end
  end

  def delimited(number)
    ActiveSupport::NumberHelper.number_to_delimited(number)
  end
end
