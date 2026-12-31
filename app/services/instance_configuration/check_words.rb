# frozen_string_literal: true

module InstanceConfiguration
  # What a check found, as a banner: a title, and one or two sentences that say
  # what to do. The words come from the kind of result, never from an error's
  # own text, which can repeat an address or an account.
  class CheckWords
    PASSED = {
      "general" => [ "The addresses work", "Both are web addresses Logister can use in links." ],
      "background_jobs" => [ "Background jobs are working", "Redis answered and workers are running." ],
      "email" => [ "The mail server accepted the sign-in", "No email was sent." ],
      "clickhouse" => [ "ClickHouse is ready", "It answered, its tables match, and it has every event from the last day." ],
      "archive_storage" => [ "Archive storage is working", "Logister wrote, read and deleted one small file." ],
      "github" => [ "GitHub accepted the App", "Its App ID and private key work." ],
      "authentication" => [ "These settings fit together", "Nothing is missing." ],
      "public_site" => [ "These settings fit together", "Nothing is missing." ],
      "observability" => [ "These settings fit together", "Nothing is missing. No test error was sent." ]
    }.freeze

    UNREACHABLE = {
      "general" => "One of the addresses isn’t a web address. Both have to start with https:// or http://.",
      "background_jobs" => "Logister couldn’t reach Redis. Check that Redis is running and that every Redis address on this page is right.",
      "clickhouse" => "Logister couldn’t get an answer from ClickHouse. Check that it is running and that its address, account and password are right.",
      "archive_storage" => "Logister couldn’t write, read and delete a test file. Check the bucket, the region and both parts of the access key.",
      "github" => "GitHub didn’t accept the App. Check that the App ID and the private key belong to the same App.",
      "authentication" => "One of these settings can’t be used. Check the numbers and the email domains.",
      "public_site" => "One of the addresses isn’t a web address. Each has to start with https:// or http://.",
      "observability" => "The address errors are sent to isn’t a web address. It has to start with https:// or http://."
    }.freeze

    def initialize(outcome)
      @outcome = outcome
    end

    def title
      return passed_words.first if @outcome.passed?

      @outcome.refused? ? "Nothing was checked" : failed_title
    end

    def detail
      return [ passed_words.last, unsaved_note ].compact.join(" ") if @outcome.passed?

      [ reason, "Nothing on this page was changed." ].join(" ")
    end

    # Why it failed and what to do, without saying what was or wasn't saved.
    def reason
      return ProblemWords.by_setting(@outcome.problems).map { |key, words| "#{Wording.title(key)}: #{words}" }.join(" ") if @outcome.refused?

      case @outcome.section
      when "background_jobs" then jobs_reason
      when "clickhouse" then clickhouse_reason
      when "authentication", "public_site" then errored? ? UNREACHABLE.fetch(@outcome.section) : @outcome.summary
      else UNREACHABLE.fetch(@outcome.section)
      end
    end

    private

    def details
      @outcome.details
    end

    def errored?
      details["error_class"].present?
    end

    def unsaved_note
      "What you typed isn’t saved yet." unless @outcome.saved?
    end

    def failed_title
      {
        "background_jobs" => "Background jobs need a look",
        "clickhouse" => details["ready"] ? "ClickHouse doesn’t have every event yet" : "ClickHouse isn’t ready",
        "archive_storage" => "Archive storage didn’t pass",
        "github" => "GitHub didn’t accept the App"
      }.fetch(@outcome.section, "The check found a problem")
    end

    def passed_words
      return PASSED.fetch(@outcome.section) unless off?

      [ "The GitHub App isn’t set up", "There was nothing to check." ]
    end

    def off?
      @outcome.section == "github" && details["configured"] == false
    end

    def jobs_reason
      return UNREACHABLE.fetch("background_jobs") if errored?
      return "Redis answered, but no worker is running. Start a worker process, then check again." if details["sidekiq_processes"].to_i.zero?

      "The workers have fewer database connections than they can use at once. Raise DB_POOL in your deploy’s environment, or lower the number of jobs each worker runs at once."
    end

    def clickhouse_reason
      return UNREACHABLE.fetch("clickhouse") if errored? || details["healthy"] == false
      return "ClickHouse answered, but Logister’s tables are missing or don’t match. Prepare the tables, then check again." unless details["ready"]

      "It answered and its tables match, but some events from the last day aren’t there yet. Copy the history, then check again."
    end
  end
end
