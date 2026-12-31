# frozen_string_literal: true

module InstanceConfiguration
  # Sends the two test emails with the settings in effect and records how it
  # went: one straight to the mail server, one through the job queue, the way
  # alerts go out. Run it after the server and sign-in passed their check.
  #
  # About the queued one Logister only knows that it was queued. A worker sends
  # it later, with the settings that worker started with.
  class EmailTest
    SENT = "sent"
    NOT_SENT = "not_sent"
    NOT_QUEUED = "not_queued"

    SUMMARIES = {
      SENT => "One test email was sent and one was added to the job queue.",
      NOT_SENT => "The mail server accepted the sign-in but the test email was not sent.",
      NOT_QUEUED => "One test email was sent, but the second could not be added to the job queue."
    }.freeze

    def self.call(...)
      new(...).call
    end

    # The outcome of the latest test when it ran against the settings in effect
    # now: SENT, NOT_SENT, NOT_QUEUED, or nil.
    def self.latest_outcome
      check = ServiceChecks.latest("email")
      check.facts["test_email"] if check&.current?
    end

    def initialize(recipient:, actor:, request_id: nil)
      @recipient = recipient
      @actor = actor
      @request_id = request_id
    end

    # SENT, NOT_SENT or NOT_QUEUED.
    def call
      outcome = send_directly ? (add_to_queue ? SENT : NOT_QUEUED) : NOT_SENT
      ServiceChecks.record!(
        "email",
        result: Diagnostics::Result.new(success: outcome == SENT, summary: SUMMARIES.fetch(outcome), details: { "test_email" => outcome }),
        fingerprint: InstanceConfiguration.fingerprint("email"),
        actor: @actor,
        request_id: @request_id,
        destination_host: CandidateCheck.call("email", values: {}).destination_host
      )
      outcome
    end

    private

    def send_directly
      InstallationMailer.configuration_test(@recipient, delivery: "direct").deliver_now
      true
    rescue StandardError => error
      log("direct", error)
    end

    def add_to_queue
      job = InstallationMailer.configuration_test(@recipient, delivery: "queued").deliver_later
      job != false
    rescue StandardError => error
      log("queued", error)
    end

    # The class only: a mail server's answer can repeat the account or address.
    def log(delivery, error)
      Rails.logger.warn("instance email test failed delivery=#{delivery} error=#{error.class}")
      false
    end
  end
end
