# frozen_string_literal: true

module InstanceConfiguration
  # Runs one service's check and records it: in the change history, which is
  # what every page reads its state from, and on the service's setup step, which
  # first-run setup needs before it can finish.
  #
  # values are what someone typed and has not saved. The check uses them on top
  # of the settings in effect, so nothing has to be saved to find out whether it
  # works. It saves nothing and sends no email.
  class ServiceCheckRun
    Outcome = Data.define(:section, :result, :problems, :fingerprint, :destination_host, :saved) do
      def passed?
        problems.empty? && result.success?
      end

      # The values were not worth trying: a wrong address, or a saved secret
      # that would have gone somewhere new.
      def refused?
        problems.any?
      end

      # The check ran against the settings in effect, not against typed values.
      def saved?
        saved
      end

      def details
        result.details.to_h
      end

      def summary
        result.summary
      end
    end

    def self.call(...)
      new(...).call
    end

    def initialize(section, actor:, values: {}, request_id: nil)
      @section = Registry.section!(section).key
      @actor = actor
      @values = values.to_h.slice(*Registry.definitions_for(@section).map(&:key))
      @request_id = request_id
    end

    def call
      candidate = CandidateCheck.call(@section, values: @values, operation: :test)
      result = candidate.valid? ? Diagnostics.call(@section, values: effective_values) : refusal(candidate)

      mark_setup_step!(result)
      ServiceChecks.record!(
        @section,
        result: result,
        fingerprint: fingerprint,
        actor: @actor,
        request_id: @request_id,
        destination_host: candidate.destination_host
      )

      Outcome.new(
        section: @section,
        result: result,
        problems: candidate.problems,
        fingerprint: fingerprint,
        destination_host: candidate.destination_host,
        saved: fingerprint == ServiceChecks.connection_fingerprint(@section)
      )
    end

    private

    def overrides
      @overrides ||= InstanceConfiguration.candidate_overrides(@section, @values)
    end

    # A service that is switched off, by whoever, still gets a real check of its
    # connection.
    def effective_values
      InstanceConfiguration.values_for(@section, overrides: overrides).merge(ServiceChecks::CONNECTION_OVERRIDES.fetch(@section, {}))
    end

    def fingerprint
      @fingerprint ||= ServiceChecks.connection_fingerprint(@section, overrides: overrides)
    end

    def refusal(candidate)
      Diagnostics::Result.new(success: false, summary: candidate.errors.to_sentence, details: { "candidate_rejected" => true })
    end

    def mark_setup_step!(result)
      step = Installation.current.installation_steps.find_or_create_by!(key: @section)
      if result.success?
        step.mark_verified!(fingerprint: fingerprint, user: @actor, details: result.details)
      elsif !step.verified?
        step.mark_configured!(fingerprint: fingerprint)
      end
    end
  end
end
