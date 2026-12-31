# frozen_string_literal: true

module InstanceConfiguration
  # Projects whose API rate limit replaces the instance default, for the
  # instance's API rate limits page.
  #
  # The limits are columns on the project and nothing says who set them, so
  # set_by and set_at are nil until a change is recorded with record_change!.
  # That writes one change-history row per change, under
  # "project_rate_limit.<project id>", and never the numbers themselves.
  class ProjectRateLimitOverrides
    HISTORY_PREFIX = "project_rate_limit."

    COLUMNS = {
      requests: :public_api_rate_limit_requests_override,
      period_seconds: :public_api_rate_limit_period_seconds_override,
      auth_failure_requests: :public_api_auth_failure_rate_limit_requests_override
    }.freeze

    # requests, period_seconds and auth_failure_requests are the limits that
    # apply to the project, its own where it has one and the default otherwise.
    # own names the ones that are the project's own.
    Row = Data.define(:project, :requests, :period_seconds, :auth_failure_requests, :own, :set_by, :set_at) do
      # "3,000 a minute"
      def limit_words
        ProjectRateLimitOverrides.limit_words(requests, period_seconds)
      end
    end

    class << self
      # Every project with a limit of its own, by name. Projects being deleted
      # are left out; archived ones stay, because the limit returns with them.
      def all
        projects = scope.order(:name, :id).to_a
        changes = latest_changes(projects)
        projects.map { |project| build_row(project, changes[history_key(project)]) }
      end

      def count
        scope.count
      end

      # Call after a project's own limit is set, changed or cleared.
      def record_change!(project, actor:, request_id: nil)
        InstanceConfiguration.audit!(
          key: history_key(project),
          action: own_limits(project).any? ? "updated" : "removed",
          actor: actor,
          request_id: request_id,
          details: { "project_uuid" => project.uuid }
        )
      end

      # "1,200 a minute", "500 every 30 seconds"
      def limit_words(requests, period_seconds)
        period = case period_seconds.to_i
        when 1 then "a second"
        when 60 then "a minute"
        when 3600 then "an hour"
        else "every #{ActiveSupport::NumberHelper.number_to_delimited(period_seconds)} seconds"
        end
        "#{ActiveSupport::NumberHelper.number_to_delimited(requests)} #{period}"
      end

      private

      def scope
        COLUMNS.values
          .map { |column| Project.where.not(column => nil) }
          .reduce(:or)
          .where(purge_requested_at: nil)
      end

      def latest_changes(projects)
        return {} if projects.empty?

        InstanceSettingChange
          .where(key: projects.map { |project| history_key(project) })
          .select("DISTINCT ON (instance_setting_changes.key) instance_setting_changes.*")
          .order(:key, created_at: :desc, id: :desc)
          .includes(:actor)
          .index_by(&:key)
      end

      def build_row(project, change)
        Row.new(
          project: project,
          requests: project.public_api_rate_limit_requests_effective(Project.default_public_api_rate_limit_requests),
          period_seconds: project.public_api_rate_limit_period_seconds_effective(Project.default_public_api_rate_limit_period_seconds),
          auth_failure_requests: project.public_api_auth_failure_rate_limit_requests_effective(Project.default_public_api_auth_failure_rate_limit_requests),
          own: own_limits(project),
          set_by: change&.actor,
          set_at: change&.created_at
        )
      end

      def own_limits(project)
        COLUMNS.filter_map { |name, column| name unless project.public_send(column).nil? }
      end

      def history_key(project)
        "#{HISTORY_PREFIX}#{project.id}"
      end
    end
  end
end
