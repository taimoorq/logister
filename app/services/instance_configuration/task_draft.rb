# frozen_string_literal: true

module InstanceConfiguration
  # What one administrator has typed in a settings task (Set up email, for
  # example) before its last step checks and saves it. The values wait on the
  # server as ciphertext, so a typed password is never sent back to the browser.
  #
  # A blank value is kept too: it means "remove what is saved". A blank secret
  # means "keep the saved one", so it is never stored.
  class TaskDraft
    LIFETIME = 12.hours

    attr_reader :task, :user

    def initialize(task:, user:)
      @task = task.to_s
      @user = user
    end

    # { "email.smtp_address" => "smtp.example.com" }
    def values
      @values ||= rows.each_with_object({}) do |row, values|
        values[row.key] = Cipher.unseal(row.encrypted_value)
      rescue ActiveSupport::MessageEncryptor::InvalidMessage
        next
      end
    end

    def empty?
      values.empty?
    end

    def typed?(key)
      values.key?(key.to_s)
    end

    # Keeps what was typed. A value that is the saved one again is no longer a
    # change, so it is dropped: the last step only saves what differs.
    def store!(typed)
      now = Time.current
      unchanged = []
      records = typed.to_h.filter_map do |key, value|
        definition = Registry.definition!(key)
        next if definition.secret? && value.blank?

        if !definition.secret? && value.to_s == InstanceSettingsForm.shown_value(InstanceConfiguration.entry(key))
          unchanged << definition.key
          next
        end

        { user_id: user.id, task: task, key: definition.key, encrypted_value: Cipher.seal(value.to_s), created_at: now, updated_at: now }
      end

      InstanceSettingDraft.transaction do
        InstanceSettingDraft.where(user_id: user.id, task: task, key: unchanged).delete_all if unchanged.any?
        InstanceSettingDraft.upsert_all(records, unique_by: %i[user_id task key], update_only: %i[encrypted_value]) if records.any?
      end
      @values = nil
    end

    def discard!
      InstanceSettingDraft.where(user_id: user.id, task: task).delete_all
      self.class.discard_expired!
      @values = nil
    end

    def self.discard_expired!
      InstanceSettingDraft.where(updated_at: ...LIFETIME.ago).delete_all
    end

    private

    def rows
      InstanceSettingDraft.where(user_id: user.id, task: task, updated_at: LIFETIME.ago..)
    end
  end
end
