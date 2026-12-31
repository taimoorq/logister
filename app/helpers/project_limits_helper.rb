# frozen_string_literal: true

# The words of the Rate limits page.
module ProjectLimitsHelper
  # "1,200 a minute"
  def limit_words(number, seconds)
    InstanceConfiguration::ProjectRateLimitOverrides.limit_words(number, seconds)
  end

  def project_limits_words(limits)
    "Each of its keys may send #{number_with_delimiter(limits.requests)} requests #{rate_limit_period_words(limits.period_seconds)}."
  end

  def project_limits_sentence(limits)
    source = limits.own? ? "has a limit of its own" : "follows this instance’s default"
    "#{limits.project.name} #{source}. #{project_limits_words(limits)}"
  end

  def project_limit_pill(own)
    own ? settings_pill("This project", tone: :success) : settings_pill("Instance default")
  end

  def project_limit_reset_facts(limits)
    changes = []
    if limits.own_requests?
      changes << "each key may send #{limit_words(limits.default_requests, limits.default_period_seconds)} instead of #{limit_words(limits.requests, limits.period_seconds)}"
    end
    if limits.own_failed_sign_ins?
      changes << "#{number_with_delimiter(limits.default_failed_sign_ins)} failed sign-ins are allowed instead of #{number_with_delimiter(limits.failed_sign_ins)}"
    end
    {
      changes: "From the next request, #{changes.to_sentence}.",
      stays: "Every key, and everything already received. Other projects are not affected."
    }
  end
end
