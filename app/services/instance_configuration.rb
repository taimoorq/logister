# frozen_string_literal: true

require "digest"

module InstanceConfiguration
  REDIS_ROLE_KEYS = {
    cache: "background_jobs.cache_redis_url",
    rate_limit: "background_jobs.rate_limit_redis_url",
    sidekiq: "background_jobs.sidekiq_redis_url"
  }.freeze

  Entry = Struct.new(
    :definition, :effective_value, :saved_value, :environment_value, :active_environment_key, :source,
    keyword_init: true
  ) do
    delegate :key, :label, :env_key, :type, :secret?, :restart_required?, to: :definition

    def environment_override?
      source == :environment
    end

    def saved?
      !saved_value.nil?
    end
  end

  module_function

  def value(key, overrides: {})
    entry(key, overrides: overrides).effective_value
  end

  def redis_url(role, overrides: {})
    role_key = REDIS_ROLE_KEYS.fetch(role.to_sym)
    value(role_key, overrides: overrides).presence || value("background_jobs.redis_url", overrides: overrides)
  end

  def entry(key, overrides: {})
    definition = Registry.definition!(key)
    saved_value = saved_value_for(definition.key)
    environment_value, active_environment_key = environment_resolution_for(definition)

    raw_value, source = if !environment_value.nil?
      [ environment_value, :environment ]
    elsif overrides.key?(definition.key)
      [ overrides.fetch(definition.key), :candidate ]
    elsif !saved_value.nil?
      [ saved_value, :database ]
    else
      [ definition.default, :default ]
    end

    Entry.new(
      definition: definition,
      effective_value: cast(definition, raw_value),
      saved_value: cast(definition, saved_value),
      environment_value: cast(definition, environment_value),
      active_environment_key: active_environment_key,
      source: source
    )
  end

  def entries_for(section, overrides: {})
    Registry.definitions_for(section).map { |definition| entry(definition.key, overrides: overrides) }
  end

  def values_for(section, overrides: {})
    entries_for(section, overrides: overrides).to_h { |entry| [ entry.key, entry.effective_value ] }
  end

  # assume holds values that count even where the environment says otherwise.
  def fingerprint(section, overrides: {}, assume: {})
    values = values_for(section, overrides: overrides).merge(assume)
    if section.to_s.tr("-", "_") == "clickhouse"
      values["clickhouse.mode"] = values["clickhouse.mode"] == "disabled" ? "disabled" : "enabled_connection"
    end
    canonical = values.sort.to_h.transform_values { |value| Digest::SHA256.hexdigest(value.to_s) }
    Digest::SHA256.hexdigest(canonical.to_json)
  end

  def save_section!(section, values:, clear_keys:, actor:, request_id: nil)
    definitions = Registry.definitions_for(section)
    permitted_keys = definitions.map(&:key)
    clear_keys = Array(clear_keys) & permitted_keys

    InstanceSetting.transaction do
      keeping_previous_email_settings(section, actor: actor) do
        definitions.each do |definition|
          if clear_keys.include?(definition.key)
            remove!(definition, actor: actor, request_id: request_id)
            next
          end

          next unless values.key?(definition.key)

          raw_value = values.fetch(definition.key)
          next if definition.secret? && raw_value.blank?

          if raw_value.blank?
            remove!(definition, actor: actor, request_id: request_id)
          else
            persist!(definition, raw_value, actor: actor, request_id: request_id)
          end
        end
      end
    end
  end

  # Saves the settings of one instance settings page. A page can hold settings
  # from more than one registry section (Email holds the sender address from
  # General), so this saves each section's share in one transaction. values and
  # clear_keys for settings on other pages are ignored.
  def save_page!(page, values:, actor:, clear_keys: [], request_id: nil)
    page = Pages.find!(page)
    values = values.to_h.slice(*page.setting_keys)
    clear_keys = Array(clear_keys) & page.setting_keys

    InstanceSetting.transaction do
      keeping_previous_email_settings(page.section_keys, actor: actor) do
        page.section_keys.each do |section|
          save_section!(section, values: values, clear_keys: clear_keys, actor: actor, request_id: request_id)
        end
      end
    end
  end

  def candidate_overrides(section, values)
    Registry.definitions_for(section).each_with_object({}) do |definition, overrides|
      next unless values.key?(definition.key)

      raw_value = values.fetch(definition.key)
      next if definition.secret? && raw_value.blank?

      overrides[definition.key] = raw_value
    end
  end

  def audit!(key:, action:, actor:, request_id: nil, details: {})
    InstanceSettingChange.create!(
      key: key,
      action: action,
      actor: actor,
      request_id: request_id,
      details: details
    )
  end

  def environment_resolution_for(definition)
    value = ENV[definition.env_key]
    if definition.key == "archive_storage.service" && value.present?
      normalized = %w[amazon s3].include?(value.to_s) ? "s3" : "local"
      return [ normalized, definition.env_key ]
    end
    return [ value, definition.env_key ] if value.present?

    if definition.key == "clickhouse.mode" && ENV["LOGISTER_CLICKHOUSE_ENABLED"].present?
      value = ActiveModel::Type::Boolean.new.cast(ENV["LOGISTER_CLICKHOUSE_ENABLED"]) ? "dual_write" : "disabled"
      return [ value, "LOGISTER_CLICKHOUSE_ENABLED" ]
    end

    if definition.key == "archive_storage.service" && ENV["ACTIVE_STORAGE_SERVICE"].present?
      value = %w[amazon s3].include?(ENV["ACTIVE_STORAGE_SERVICE"].to_s) ? "s3" : "local"
      return [ value, "ACTIVE_STORAGE_SERVICE" ]
    end

    [ nil, nil ]
  end

  def cast(definition, value)
    return nil if value.nil?

    case definition.type
    when :boolean
      ActiveModel::Type::Boolean.new.cast(value)
    when :integer
      Integer(value, exception: false) || definition.default.to_i
    when :select
      allowed = Array(definition.options).map(&:last).map(&:to_s)
      normalized = value.to_s.strip
      allowed.find { |option| option.casecmp?(normalized) } || definition.default.to_s
    else
      value.to_s
    end
  end

  # Email settings saved inside the block can be put back afterwards; see
  # PreviousEmailSettings. Saves of other sections pass straight through.
  def keeping_previous_email_settings(sections, actor:, &block)
    return yield unless Array(sections).any? { |section| PreviousEmailSettings.covers_section?(section) }

    PreviousEmailSettings.keep(actor: actor, &block)
  end
  private_class_method :keeping_previous_email_settings

  def saved_value_for(key)
    InstanceSetting.find_by(key: key)&.value
  rescue ActiveRecord::AdapterError, ActiveSupport::MessageEncryptor::InvalidMessage
    nil
  end
  private_class_method :saved_value_for

  def persist!(definition, raw_value, actor:, request_id:)
    setting = InstanceSetting.find_or_initialize_by(key: definition.key)
    setting.value = raw_value
    setting.updated_by_user = actor
    action = setting.new_record? ? "created" : "updated"
    setting.save!
    audit!(
      key: definition.key,
      action: action,
      actor: actor,
      request_id: request_id,
      details: { "section" => definition.section, "secret" => definition.secret?, "restart_required" => definition.restart_required? }
    )
  end
  private_class_method :persist!

  def remove!(definition, actor:, request_id:)
    setting = InstanceSetting.find_by(key: definition.key)
    return unless setting

    setting.destroy!
    audit!(
      key: definition.key,
      action: "removed",
      actor: actor,
      request_id: request_id,
      details: { "section" => definition.section, "secret" => definition.secret? }
    )
  end
  private_class_method :remove!
end
