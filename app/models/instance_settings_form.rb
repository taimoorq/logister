# frozen_string_literal: true

# What an administrator typed on one instance settings page: works out which
# settings really changed, says in plain words why a value was refused, and
# saves the rest.
#
# A page submits every typed field together, because some belong together (a
# server and the password sent to it). Each field comes with the value the page
# showed (seen), so a field nobody touched is never saved again, and a setting
# someone else changed in the meantime is not overwritten.
class InstanceSettingsForm
  CLICKHOUSE_CONNECTION = %w[
    clickhouse.url clickhouse.database clickhouse.username clickhouse.password clickhouse.events_table clickhouse.spans_table
  ].freeze

  attr_reader :page, :errors, :saved_keys

  # What a field shows: the saved value, or the default nobody changed yet.
  # Never a secret. For a setting the environment controls, the value saved to
  # fall back on, which may be none.
  def self.shown_value(entry)
    return "" if entry.secret?

    value = entry.environment_override? || entry.saved? ? entry.saved_value : entry.effective_value
    entry.type == :boolean && !value.nil? ? (value ? "1" : "0") : value.to_s
  end

  def initialize(page:, actor:, params: {}, request_id: nil)
    @page = page
    @actor = actor
    @request_id = request_id
    @typed = pick(params[:settings])
    @seen = pick(params[:seen])
    @clear_keys = Array(params[:clear_keys]).map(&:to_s) & page.setting_keys
    @errors = {}
    @saved_keys = []
  end

  def entry(key)
    entries.fetch(key)
  end

  # What the field for this setting holds now. A typed secret is not given back.
  def field_value(key)
    return "" if entry(key).secret?

    @typed.fetch(key) { self.class.shown_value(entry(key)) }
  end

  def clearing?(key)
    @clear_keys.include?(key)
  end

  # Typed values that differ from what the page showed. A blank secret means
  # "keep the saved one".
  def changes
    @changes ||= @typed.each_with_object({}) do |(key, value), changes|
      definition = entry(key).definition
      value = normalize(definition, value)
      next if definition.secret? && value.blank?
      next if value == @seen.fetch(key) { self.class.shown_value(entry(key)) }

      changes[key] = value
    end
  end

  def changed?
    changes.any? || clearing_saved_keys.any?
  end

  def valid?
    @errors = {}
    find_stale_settings
    find_wrong_numbers
    find_candidate_problems if errors.empty?
    guard_clickhouse_reads if errors.empty?
    errors.empty?
  end

  def save
    return false unless valid?

    @saved_keys = changes.keys | clearing_saved_keys
    return true if @saved_keys.empty?

    verified = verified_steps_that_still_hold
    InstanceConfiguration.save_page!(page.key, values: changes, clear_keys: @clear_keys, actor: @actor, request_id: @request_id)
    InstanceConfiguration::Runtime.apply!
    reopen_setup_steps(except: verified)
    true
  end

  # True when a saved change only reaches processes that start after it.
  def restart_needed?
    saved_keys.any? { |key| !entry(key).environment_override? && InstanceConfiguration::Wording.needs_restart?(key) }
  end

  # Every change only stored a value to fall back on: the environment still decides.
  def only_fallbacks?
    saved_keys.any? && saved_keys.all? { |key| entry(key).environment_override? }
  end

  private

  def entries
    @entries ||= page.entries.index_by(&:key)
  end

  def pick(raw)
    return {} unless raw.respond_to?(:permit)

    raw.permit(*page.setting_keys).to_h.slice(*page.setting_keys).transform_values(&:to_s)
  end

  def normalize(definition, value)
    value = value.strip
    definition.type == :integer && value.present? ? value.delete(",") : value
  end

  def clearing_saved_keys
    @clear_keys.select { |key| entry(key).saved? }
  end

  def find_stale_settings
    changes.each_key do |key|
      shown = self.class.shown_value(entry(key))
      next if entry(key).secret? || !@seen.key?(key) || @seen[key] == shown || changes[key] == shown

      errors[key] = "Someone else changed this while you were typing. It is now #{shown.presence || 'empty'}. Check it, then save again."
      @seen[key] = shown
    end
  end

  def find_wrong_numbers
    changes.each do |key, value|
      next unless entry(key).type == :integer

      problem = InstanceConfiguration::ProblemWords.number_problem(key, value)
      errors[key] ||= problem if problem
    end
  end

  def find_candidate_problems
    problems = page.section_keys.flat_map do |section|
      InstanceConfiguration::CandidateCheck.call(section, values: candidate_values, clear_keys: @clear_keys).problems
    end
    errors.merge!(InstanceConfiguration::ProblemWords.by_setting(problems))
  end

  # Clearing a field puts the default back, so that is the value to judge.
  def candidate_values
    changes.to_h do |key, value|
      [ key, value.blank? ? InstanceConfiguration::Registry.definition!(key).default.to_s : value ]
    end
  end

  # Dashboards may only read from a ClickHouse that a check found complete, so
  # neither its use nor its address changes to one that has not been checked.
  def guard_clickhouse_reads
    return unless page.key == :analytics

    switching = changes["clickhouse.mode"] == "read_preferred"
    moving = (changes.keys & CLICKHOUSE_CONNECTION).any? && entry("clickhouse.mode").effective_value == "read_preferred"
    return unless switching || moving
    return if InstanceConfiguration::ServiceChecks.ready_for_reads?(overrides: changes)

    key = switching ? "clickhouse.mode" : (changes.keys & CLICKHOUSE_CONNECTION).first
    errors[key] = "Dashboards can only read from a ClickHouse that passed its check with the whole history copied. Press Check first, then save once it passes."
  end

  def verified_steps_that_still_hold
    steps = Installation.current_if_available&.installation_steps&.where(key: page.section_keys, status: "verified").to_a
    steps.select do |step|
      overrides = InstanceConfiguration.candidate_overrides(step.key, candidate_values)
      step.configuration_fingerprint == InstanceConfiguration.fingerprint(step.key, overrides: overrides)
    end.map(&:key)
  end

  # First-run setup only finishes on settings that were checked as they are.
  def reopen_setup_steps(except:)
    installation = Installation.current
    (page.section_keys - except).each do |section|
      next unless saved_keys.any? { |key| entry(key).definition.section == section }

      installation.installation_steps.find_or_create_by!(key: section)
        .mark_configured!(fingerprint: InstanceConfiguration.fingerprint(section))
    end
  end
end
