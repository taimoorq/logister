# frozen_string_literal: true

module InstanceConfiguration
  # Creates the tables Logister needs in ClickHouse, or repairs them, and
  # records it. Works before ClickHouse is used for anything. True when they are
  # there and match.
  class AnalyticsTables
    HISTORY_KEY = "section.clickhouse"

    def self.prepare!(actor:, request_id: nil)
      # Another web process may have saved the connection since this one started.
      Runtime.apply!
      client = connection
      result = Logister::ClickhouseSchemaRepairer.call(client: client)
      record("schema_repaired", actor, request_id, result.slice(:loaded_statements, :repaired_columns, :rebuilt_views).stringify_keys)
      true
    rescue StandardError => error
      Rails.logger.warn("admin ClickHouse schema repair failed: #{error.class}")
      record("schema_repair_failed", actor, request_id, { "error_class" => error.class.name })
      false
    ensure
      client&.close
    end

    # Signs in with the account for changing tables where there is one. Forced
    # on, since the tables are made before the first event is copied.
    def self.connection
      config = Rails.configuration.x.logister.dup
      config.clickhouse_username = InstanceConfiguration.value("clickhouse.migration_username").presence || config.clickhouse_username
      config.clickhouse_password = InstanceConfiguration.value("clickhouse.migration_password").presence || config.clickhouse_password
      Logister::ClickhouseClient.new(config: config, force_enabled: true)
    end
    private_class_method :connection

    def self.record(action, actor, request_id, details)
      InstanceConfiguration.audit!(key: HISTORY_KEY, action: action, actor: actor, request_id: request_id, details: { "section" => "clickhouse" }.merge(details))
    end
    private_class_method :record
  end
end
