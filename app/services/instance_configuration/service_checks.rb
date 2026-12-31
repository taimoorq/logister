# frozen_string_literal: true

require "openssl"

module InstanceConfiguration
  # When each instance service was last checked, by whom, and how it went.
  #
  # Every check already leaves one row in the change history, under
  # "section.<key>" with the action test_passed or test_failed. That row is the
  # record, so this class writes it and reads the latest one per service. It
  # adds a keyed digest of the settings the check ran against, which is how a
  # reader tells a check of the settings in effect from one that tested values
  # that were never saved or have changed since. No value is ever recorded.
  class ServiceChecks
    PASSED = "test_passed"
    FAILED = "test_failed"
    DIGEST_PURPOSE = "logister-instance-check-settings-v1"

    # Settings outside a service's own section that its check also vouches for.
    # Email is sent from the sender address, which the registry keeps in General.
    RELATED_SETTINGS = { "email" => %w[general.email_from] }.freeze

    # Details of a check worth keeping beside its summary. None is a secret.
    FACT_KEYS = {
      "background_jobs" => %w[sidekiq_processes],
      "email" => %w[test_email],
      "clickhouse" => %w[healthy ready ready_for_reads postgres_events clickhouse_events coverage_gap_count]
    }.freeze

    # ClickHouse is connected and its tables prepared before anything uses it.
    # Its mode says only what it is used for, so a check made while it was off
    # still vouches for the same connection once it is on, also when it is the
    # deploy's environment that turns it on.
    CONNECTION_OVERRIDES = { "clickhouse" => { "clickhouse.mode" => "dual_write" } }.freeze

    Check = Data.define(:service, :passed, :summary, :checked_at, :checked_by, :destination_host, :facts, :current) do
      def passed?
        passed
      end

      def failed?
        !passed
      end

      # True when the check ran against the settings in effect now.
      def current?
        current
      end
    end

    class << self
      # result is an InstanceConfiguration::Diagnostics::Result; fingerprint is
      # InstanceConfiguration.fingerprint for the values that were checked.
      def record!(service, result:, fingerprint:, actor:, request_id: nil, destination_host: nil)
        section = Registry.section!(service).key
        InstanceConfiguration.audit!(
          key: history_key(section),
          action: result.success? ? PASSED : FAILED,
          actor: actor,
          request_id: request_id,
          details: {
            "section" => section,
            "summary" => result.summary,
            "destination_host" => destination_host,
            "settings_digest" => settings_digest(section, fingerprint),
            "facts" => result.details.to_h.slice(*FACT_KEYS.fetch(section, [])).presence
          }.compact
        )
      end

      # The latest check of one service, or nil when it has never been checked.
      def latest(service)
        latest_by_service[Registry.section!(service).key]
      end

      # True when the latest check of ClickHouse ran against these settings and
      # found the whole history copied, so dashboards may read from it. overrides
      # are typed values that are not saved yet.
      def ready_for_reads?(overrides: {})
        row = InstanceSettingChange.where(key: history_key("clickhouse"), action: [ PASSED, FAILED ])
          .order(created_at: :desc, id: :desc).first
        return false unless row && row.details["facts"].to_h["ready_for_reads"] == true

        fingerprint = connection_fingerprint("clickhouse", overrides: InstanceConfiguration.candidate_overrides("clickhouse", overrides))
        row.details["settings_digest"] == settings_digest("clickhouse", fingerprint)
      end

      # { "email" => Check, ... } for every service that has been checked.
      def latest_by_service
        rows = InstanceSettingChange
          .where(key: Registry.sections.map { |section| history_key(section.key) }, action: [ PASSED, FAILED ])
          .select("DISTINCT ON (instance_setting_changes.key) instance_setting_changes.*")
          .order(:key, created_at: :desc, id: :desc)
          .includes(:actor)
          .to_a
        verified_steps = rows.all? { |row| row.details["settings_digest"].present? } ? {} : verified_setup_steps

        rows.to_h do |row|
          section = row.key.delete_prefix("section.")
          [ section, build_check(section, row, verified_steps[section]) ]
        end
      end

      # The fingerprint a check is recorded and recognised by.
      def connection_fingerprint(section, overrides: {})
        InstanceConfiguration.fingerprint(section, overrides: overrides, assume: CONNECTION_OVERRIDES.fetch(section.to_s, {}))
      end

      # Keyed with the application's secret, so the stored digest says nothing
      # about the settings to anyone who can only read the change history.
      def settings_digest(service, fingerprint)
        related = RELATED_SETTINGS.fetch(service.to_s, []).map { |setting| InstanceConfiguration.value(setting).to_s }
        key = Rails.application.key_generator.generate_key(DIGEST_PURPOSE, 32)
        OpenSSL::HMAC.hexdigest("SHA256", key, [ fingerprint.to_s, *related ].to_json)
      end

      private

      def history_key(section)
        "section.#{section}"
      end

      def build_check(section, row, verified_step)
        Check.new(
          service: section,
          passed: row.action == PASSED,
          summary: row.details["summary"],
          checked_at: row.created_at,
          checked_by: row.actor,
          destination_host: row.details["destination_host"],
          facts: row.details["facts"].to_h,
          current: current?(section, row, verified_step)
        )
      end

      def current?(section, row, verified_step)
        fingerprint = connection_fingerprint(section)
        digest = row.details["settings_digest"]
        return digest == settings_digest(section, fingerprint) if digest.present?

        # Recorded before checks kept a digest. A pass still counts while the
        # setup step it verified holds the fingerprint of today's settings.
        row.action == PASSED && verified_step&.configuration_fingerprint == fingerprint
      end

      def verified_setup_steps
        installation = Installation.current_if_available
        return {} unless installation

        installation.installation_steps.where(status: "verified").index_by(&:key)
      end
    end
  end
end
