# frozen_string_literal: true

module InstanceConfiguration
  # Saves one switch or list choice the moment it changes, or says in one
  # sentence why not. Settings that need a task (what ClickHouse is used for) or
  # another field typed with them are refused here and offered elsewhere.
  class ImmediateChange
    Result = Data.define(:saved, :message) do
      def saved?
        saved
      end
    end

    TASK_ONLY = %w[clickhouse.mode].freeze

    # True when the setting can be a switch or a list on its page: nothing else
    # has to be typed with it and the environment does not control it.
    def self.possible?(entry)
      return false unless entry.type.in?(%i[boolean select]) && !entry.environment_override? && !TASK_ONLY.include?(entry.key)

      Registry.definitions.none? do |definition|
        definition.destination_keys.include?(entry.key) && InstanceConfiguration.value(definition.key).present?
      end
    end

    def self.call(...)
      new(...).call
    end

    def initialize(page:, key:, value:, actor:, request_id: nil)
      @page = page
      @entry = InstanceConfiguration.entry(key)
      @value = value.to_s
      @actor = actor
      @request_id = request_id
    end

    def call
      reason = refusal
      return Result.new(saved: false, message: "Not saved. #{reason}") if reason

      form = InstanceSettingsForm.new(
        page: @page,
        params: ActionController::Parameters.new(settings: { @entry.key => @value }),
        actor: @actor,
        request_id: @request_id
      )
      return Result.new(saved: false, message: "Not saved. #{form.errors.values.first}") unless form.save

      Result.new(saved: true, message: saved_message)
    end

    private

    def refusal
      if @entry.environment_override?
        "Your deploy’s environment sets this with #{@entry.active_environment_key}. Change it there."
      elsif !self.class.possible?(@entry)
        "This one has to be saved together with other fields on the page."
      elsif allowed_values.exclude?(@value)
        "Choose one of the options."
      else
        missing_companion
      end
    end

    def allowed_values
      Wording.options(@entry.definition).map(&:last)
    end

    # What has to be there before this can be switched on.
    def missing_companion
      case [ @entry.key, @value ]
      when [ "authentication.registration_mode", "allowed_domains" ]
        "Add an email domain below and save it, then choose this again." if registration_domains.empty?
      when [ "authentication.turnstile_enabled", "1" ]
        "Add the site key and the secret key below and save them, then turn this on." if turnstile_keys_missing?
      when [ "archive_storage.service", "s3" ]
        "Choose a bucket first. Set up S3 storage asks for everything it needs." if InstanceConfiguration.value("archive_storage.bucket").blank?
      end
    end

    def registration_domains
      RegistrationPolicy.parse_domains(InstanceConfiguration.value("authentication.registration_allowed_domains"))
    end

    def turnstile_keys_missing?
      %w[authentication.turnstile_site_key authentication.turnstile_secret_key].any? { |key| InstanceConfiguration.value(key).blank? }
    end

    def saved_message
      return registration_message if @entry.key == "authentication.registration_mode"
      return "Saved" unless Wording.needs_restart?(@entry.key)

      "Saved. Restart the web and worker processes to apply it."
    end

    def registration_message
      case @value
      when "closed" then "Saved. The sign-up page is closed."
      when "allowed_domains" then "Saved. Only people at #{registration_domains.to_sentence(two_words_connector: ' or ', last_word_connector: ' or ')} can sign up."
      else "Saved. The sign-up page is open to anyone."
      end
    end
  end
end
