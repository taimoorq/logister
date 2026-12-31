# frozen_string_literal: true

module InstanceConfiguration
  # How far the move of dashboards from PostgreSQL to ClickHouse has come, as
  # the five steps an administrator follows. It reads the mode in effect and
  # what the last check of those settings found, and connects to nothing.
  class AnalyticsMove
    Step = Data.define(:number, :key, :title, :done)

    STEP_TITLES = {
      connect: "Connect ClickHouse",
      prepare: "Prepare the tables",
      copy_new: "Copy new events",
      copy_history: "Copy the history and check it",
      switch: "Switch dashboards to ClickHouse"
    }.freeze

    attr_reader :mode

    def initialize(mode: InstanceConfiguration.value("clickhouse.mode"), check: ServiceChecks.latest("clickhouse"))
      @mode = mode.to_s
      @facts = check&.current? ? check.facts : {}
    end

    # ClickHouse receives a copy of new events, or already serves dashboards.
    def started?
      mode != "disabled"
    end

    # Dashboards read from ClickHouse.
    def finished?
      mode == "read_preferred"
    end

    def steps
      @steps ||= STEP_TITLES.each_with_index.map do |(key, title), index|
        Step.new(number: index + 1, key: key, title: title, done: done?(key))
      end
    end

    def total
      steps.size
    end

    # Steps finished in order from the first, so it agrees with current_step.
    def done_count
      steps.take_while(&:done).size
    end

    # The first step still to do, or nil when every step is done.
    def current_step
      steps.find { |step| !step.done }
    end

    private

    def done?(key)
      case key
      when :connect then @facts["healthy"] == true
      when :prepare then @facts["ready"] == true
      when :copy_new then started?
      when :copy_history then @facts["ready_for_reads"] == true
      when :switch then finished?
      end
    end
  end
end
