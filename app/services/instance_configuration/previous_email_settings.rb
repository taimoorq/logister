# frozen_string_literal: true

module InstanceConfiguration
  # Keeps the email settings that were saved before the last save that changed
  # them, and puts them back when asked. One step back only: the next save that
  # changes email settings replaces what is kept, and a restore uses it up.
  #
  # "Email settings" are the settings on the Email page: the email section and
  # the sender address. Only what Logister itself holds is kept. A setting the
  # environment controlled at the time of the save is left out, because the
  # value in use was never Logister's to store, and a restore leaves it alone.
  # Values are kept as the ciphertext instance_settings held, secrets included.
  class PreviousEmailSettings
    SCOPE = "email"
    SIGN_IN_KEYS = %w[email.smtp_username email.smtp_password].freeze
    EXECUTION_KEY = :logister_keeping_previous_email_settings

    # reason is nil when restored, else :nothing_to_restore or
    # :environment_controlled. keys are the settings put back, or the ones the
    # environment controls when that is why the restore was refused.
    Result = Data.define(:restored, :reason, :message, :keys) do
      def restored?
        restored
      end

      def refused?
        !restored
      end
    end

    class << self
      def setting_keys
        Pages.find!(:email).setting_keys
      end

      # True when a save of this registry section can change an email setting.
      def covers_section?(section)
        setting_keys.any? { |key| Registry.definition!(key).section == section.to_s }
      end

      # Wraps a save. When the block changes a saved email setting, the values
      # saved before it are kept, replacing any kept earlier. A save that calls
      # this inside another call is counted once, as part of the outer one.
      def keep(actor:)
        return yield if ActiveSupport::IsolatedExecutionState[EXECUTION_KEY]

        keys = setting_keys.reject { |key| environment_controlled?(key) }
        before = saved_ciphertexts(keys)
        result = marking_execution { yield }
        store!(before, keys: keys, actor: actor) if differs?(before, saved_ciphertexts(keys))
        result
      end

      # True when there are kept values that a restore could put back.
      def available?
        InstanceSettingPreviousValue.exists?(scope: SCOPE)
      end

      # True when going back would leave email able to sign in. What is kept
      # after the very first setup is "nothing saved", and that is no way out of
      # a failed test.
      def usable?
        kept = InstanceSettingPreviousValue.where(scope: SCOPE).pluck(:key, :encrypted_value).to_h
        return false if kept.empty?

        SIGN_IN_KEYS.all? { |key| kept.key?(key) ? readable(kept[key]).present? : InstanceConfiguration.value(key).present? }
      end

      # Puts the kept values back, records each setting it changed in the
      # change history without its value, and applies them to this process.
      def restore!(actor:, request_id: nil)
        result = InstanceSetting.transaction { restore_in_transaction(actor: actor, request_id: request_id) }
        Runtime.apply! if result.restored?
        result
      end

      private

      def restore_in_transaction(actor:, request_id:)
        kept = InstanceSettingPreviousValue.where(scope: SCOPE).lock.order(:key).to_a
        return refusal(:nothing_to_restore, "There are no previous email settings to put back.") if kept.empty?

        current = saved_ciphertexts(kept.map(&:key))
        changes = kept.select { |row| readable(row.encrypted_value) != readable(current[row.key]) }
        return refusal(:nothing_to_restore, "Email settings already match the ones in use before the last save.") if changes.empty?

        controlled = changes.map { |row| InstanceConfiguration.entry(row.key) }.select(&:environment_override?)
        return refusal(:environment_controlled, environment_message(controlled), keys: controlled.map(&:key)) if controlled.any?

        changes.each { |row| put_back!(row, actor: actor, request_id: request_id) }
        InstanceSettingPreviousValue.where(scope: SCOPE).delete_all
        Result.new(restored: true, reason: nil, message: "The previous email settings are back in use.", keys: changes.map(&:key))
      end

      def put_back!(row, actor:, request_id:)
        definition = Registry.definition!(row.key)
        setting = InstanceSetting.find_or_initialize_by(key: row.key)
        if readable(row.encrypted_value).nil?
          setting.destroy! if setting.persisted?
        else
          setting.encrypted_value = row.encrypted_value
          setting.updated_by_user = actor
          setting.save!
        end

        InstanceConfiguration.audit!(
          key: row.key,
          action: "restored",
          actor: actor,
          request_id: request_id,
          details: { "section" => definition.section, "secret" => definition.secret?, "restart_required" => definition.restart_required? }
        )
      end

      def store!(before, keys:, actor:)
        InstanceSettingPreviousValue.where(scope: SCOPE).delete_all
        return if keys.empty?

        now = Time.current
        InstanceSettingPreviousValue.insert_all!(
          keys.map do |key|
            ciphertext = before[key] unless readable(before[key]).nil?
            { scope: SCOPE, key: key, encrypted_value: ciphertext, saved_by_user_id: actor&.id, created_at: now, updated_at: now }
          end
        )
      end

      def environment_controlled?(key)
        value, _variable = InstanceConfiguration.environment_resolution_for(Registry.definition!(key))
        !value.nil?
      end

      def saved_ciphertexts(keys)
        InstanceSetting.where(key: keys).pluck(:key, :encrypted_value).to_h
      end

      # A re-saved value gets new ciphertext, so only the plain values say
      # whether a setting changed.
      def differs?(before, after)
        (before.keys | after.keys).any? do |key|
          before[key] != after[key] && readable(before[key]) != readable(after[key])
        end
      end

      # The plain value, or nil for no value and for one that can no longer be
      # read. Both leave the setting on its default.
      def readable(ciphertext)
        return if ciphertext.blank?

        Cipher.unseal(ciphertext)
      rescue ActiveSupport::MessageEncryptor::InvalidMessage
        nil
      end

      def marking_execution
        ActiveSupport::IsolatedExecutionState[EXECUTION_KEY] = true
        yield
      ensure
        ActiveSupport::IsolatedExecutionState[EXECUTION_KEY] = nil
      end

      def refusal(reason, message, keys: [])
        Result.new(restored: false, reason: reason, message: message, keys: keys)
      end

      def environment_message(entries)
        named = entries.map { |entry| "#{entry.label} (#{entry.active_environment_key})" }.to_sentence(last_word_connector: " and ")
        "Nothing was put back. Your deploy's environment now sets #{named}, so Logister can't change #{entries.one? ? 'it' : 'them'}. " \
          "Change #{entries.one? ? 'it' : 'them'} in the environment, or remove the #{'variable'.pluralize(entries.size)} and try again."
      end
    end
  end
end
