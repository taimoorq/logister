# frozen_string_literal: true

module InstanceConfiguration
  # Why the check of a mail server and its sign-in failed, and which step fixes
  # it. Says nothing about what was saved: that depends on where it is shown.
  class EmailCheckWords
    attr_reader :step

    def initialize(outcome)
      @outcome = outcome
      @step = sign_in_problem? ? :sign_in : :server
    end

    def title
      return "The settings can’t be checked yet" if @outcome.refused?

      sign_in_problem? ? "The server didn’t accept the username and password" : "Logister couldn’t connect to #{@outcome.destination_host}"
    end

    def reason
      if @outcome.refused?
        ProblemWords.by_setting(@outcome.problems).map { |key, words| "#{Wording.title(key)}: #{words}" }.join(" ")
      elsif sign_in_problem?
        code ? "The server answered with code #{code}." : "The server refused the sign-in."
      elsif code
        "The server answered with code #{code}. Check its address, port and encryption."
      else
        "Check the server’s address and port, and that your network lets this Logister reach it."
      end
    end

    private

    def code
      @outcome.details["smtp_status"]
    end

    def sign_in_problem?
      @outcome.refused? || @outcome.details["error_class"] == "Net::SMTPAuthenticationError"
    end
  end
end
