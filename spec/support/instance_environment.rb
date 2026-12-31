# frozen_string_literal: true

# Removes every variable an instance setting reads from the environment, then
# puts them back, so an example sees only the settings it saves or sets itself.
RSpec.shared_context "clean instance environment" do
  around do |example|
    keys = InstanceConfiguration::Registry.definitions.map(&:env_key) +
      %w[LOGISTER_CLICKHOUSE_ENABLED ACTIVE_STORAGE_SERVICE LOGISTER_RELEASE]
    original = ENV.to_h.slice(*keys)
    keys.each { |key| ENV.delete(key) }
    example.run
  ensure
    keys.each { |key| ENV.delete(key) }
    original.each { |key, value| ENV[key] = value }
  end
end
