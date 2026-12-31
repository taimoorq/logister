# frozen_string_literal: true

# The API rate limits that apply to a project right now, and which of them are
# its own instead of the instance default.
class ProjectLimits
  attr_reader :project

  def initialize(project)
    @project = project
  end

  def requests
    project.public_api_rate_limit_requests_effective(default_requests)
  end

  def period_seconds
    project.public_api_rate_limit_period_seconds_effective(default_period_seconds)
  end

  def failed_sign_ins
    project.public_api_auth_failure_rate_limit_requests_effective(default_failed_sign_ins)
  end

  def default_requests
    Project.default_public_api_rate_limit_requests
  end

  def default_period_seconds
    Project.default_public_api_rate_limit_period_seconds
  end

  def default_failed_sign_ins
    Project.default_public_api_auth_failure_rate_limit_requests
  end

  # The accepted requests are a number and a period; either can be the project's own.
  def own_requests?
    project.public_api_rate_limit_requests_override.present? || project.public_api_rate_limit_period_seconds_override.present?
  end

  def own_failed_sign_ins?
    project.public_api_auth_failure_rate_limit_requests_override.present?
  end

  def own?
    own_requests? || own_failed_sign_ins?
  end
end
