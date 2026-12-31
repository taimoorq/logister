# frozen_string_literal: true

module InstanceConfiguration
  # What to do about values that were refused, one sentence per setting, in the
  # names the screens use. Takes CandidateCheck's problems and adds the rules a
  # check of one typed value needs (a whole number, for example).
  module ProblemWords
    MINIMUMS = Hash.new(1).freeze
    MAXIMUMS = { "email.smtp_port" => 65_535 }.freeze

    module_function

    # { "email.smtp_password" => "Type the password again. ..." }
    def by_setting(problems)
      problems.each_with_object({}) do |problem, messages|
        messages[problem.keys.first] ||= sentence(problem)
      end
    end

    def sentence(problem)
      case problem.kind
      when :not_a_web_address
        "Type a web address that starts with https:// or http://."
      when :secret_needed_again
        "Type it again: #{Wording.list(problem.changed_keys)} changed, and a saved secret only goes where it was saved for."
      when :secret_in_environment
        "Your deploy’s environment sets this with #{problem.variable}, so change #{Wording.list(problem.changed_keys)} there too."
      when :password_over_plain_http
        "Use an address that starts with https://. Over http:// the password would travel unprotected."
      when :not_email_domains
        "#{problem.entries.to_sentence(last_word_connector: ' and ')} #{problem.entries.one? ? 'isn’t an email domain' : 'aren’t email domains'}. Type them like example.com."
      when :no_email_domains
        "Type at least one email domain, such as example.com."
      else
        problem.message
      end
    end

    # What is wrong with one typed number, or nil.
    def number_problem(key, value)
      return if value.blank?

      number = Integer(value.to_s.strip.delete(","), 10, exception: false)
      minimum = MINIMUMS[key]
      maximum = MAXIMUMS[key]
      return if number && number >= minimum && (maximum.nil? || number <= maximum)

      maximum ? "Type a whole number from #{minimum} to #{maximum}." : "Type a whole number, #{minimum} or more."
    end
  end
end
