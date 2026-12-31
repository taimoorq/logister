# frozen_string_literal: true

module InstanceConfiguration
  # The words instance settings screens use for each setting: a title, a line
  # under it, help shown where it is edited, and its value as a person reads it.
  # The registry's labels name the technical setting and its environment
  # variable; these say what it does. Nothing here ever returns a secret.
  module Wording
    # default is what the row says when nothing is set, unit follows a number.
    Words = Data.define(:title, :sub, :help, :unit, :default, :options) do
      def initialize(title:, sub: nil, help: nil, unit: nil, default: nil, options: {})
        super
      end
    end

    USES_SHARED_REDIS = "Uses the Redis address"
    KEPT_SECRET_HELP = "Logister encrypts it and never shows it again. Leave this empty to keep the saved one."

    WORDS = {
      "general.public_url" => Words.new(title: "Address of this Logister", sub: "Used in emails and in every link Logister makes", help: "The address people type to open this Logister, starting with https://."),
      "general.docs_url" => Words.new(title: "Documentation address", sub: "Where the Docs links open", help: "Change it only if you host your own copy of the documentation."),
      "general.api_key_prefix" => Words.new(title: "First word of new API keys", sub: "Keys that already exist don’t change", help: "New project keys start with this word, so you can recognize them in a config file."),
      "general.email_from" => Words.new(title: "Sender address", sub: "Shown as the From address on every email", help: "It has to be verified with your email provider."),

      "background_jobs.redis_url" => Words.new(title: "Redis address", sub: "Used by everything that has no Redis address of its own", help: "Starts with redis:// or rediss://. It can hold a password, so Logister encrypts it and never shows it again. Leave this empty to keep the saved one.", default: "This server"),
      "background_jobs.sidekiq_concurrency" => Words.new(title: "Jobs each worker runs at once", sub: "Each job can use a database connection", help: "Raise it together with the size of the database connection pool."),
      "background_jobs.cache_redis_url" => Words.new(title: "Redis for the cache", sub: "Losing what it holds only slows pages down for a moment", help: "Leave this empty to keep the saved one.", default: USES_SHARED_REDIS),
      "background_jobs.rate_limit_redis_url" => Words.new(title: "Redis for rate limits", sub: "Counts the requests each key has sent", help: "Leave this empty to keep the saved one.", default: USES_SHARED_REDIS),
      "background_jobs.sidekiq_redis_url" => Words.new(title: "Redis for the job queue", sub: "Has to keep its data, or waiting jobs are lost", help: "Turn persistence on and set its eviction policy to noeviction. Leave this empty to keep the saved one.", default: USES_SHARED_REDIS),

      "email.ses_region" => Words.new(title: "Region", sub: "The Amazon SES region to send from", help: "It is in the address of the SES console. Logister works out the SMTP server from it."),
      "email.smtp_address" => Words.new(title: "SMTP server", help: "The host name of your mail server, without http://."),
      "email.smtp_port" => Words.new(title: "Port", help: "Usually 587."),
      "email.smtp_domain" => Words.new(title: "Name given to the mail server", sub: "How Logister introduces itself when it connects", help: "Mail servers call this the HELO name. Your own domain is right for most servers."),
      "email.smtp_username" => Words.new(title: "Username", help: "The SMTP username from your provider. For Amazon SES this is not your AWS account name."),
      "email.smtp_password" => Words.new(title: "Password", help: KEPT_SECRET_HELP),
      "email.starttls" => Words.new(title: "Require an encrypted connection", sub: "Refuses to send if the server doesn’t offer STARTTLS", help: "Turn it off only for a mail server on your own private network."),
      "email.open_timeout" => Words.new(title: "Wait for a connection", unit: "second", help: "How long Logister waits for the mail server to answer."),
      "email.read_timeout" => Words.new(title: "Wait for a reply", unit: "second", help: "How long Logister waits for each reply once connected."),
      "email.configuration_set" => Words.new(title: "SES configuration set", sub: "Amazon SES uses it to report deliveries", help: "The name of a configuration set in Amazon SES."),

      "clickhouse.mode" => Words.new(title: "What ClickHouse is used for", options: { "disabled" => "Nothing", "dual_write" => "A copy of new events", "read_preferred" => "Dashboards" }),
      "clickhouse.url" => Words.new(title: "Address", help: "Starts with https:// and ends with the HTTP port, usually 8443."),
      "clickhouse.database" => Words.new(title: "Database", help: "The database that holds Logister’s tables."),
      "clickhouse.username" => Words.new(title: "Account", help: "It needs to read and add rows in the database above."),
      "clickhouse.password" => Words.new(title: "Password", help: KEPT_SECRET_HELP),
      "clickhouse.events_table" => Words.new(title: "Events table"),
      "clickhouse.spans_table" => Words.new(title: "Traces table"),
      "clickhouse.migration_username" => Words.new(title: "Account for table changes", sub: "Used only to create and repair tables", help: "Leave it empty to use the account above for table changes too.", default: "Uses the account above"),
      "clickhouse.migration_password" => Words.new(title: "Password for table changes", help: KEPT_SECRET_HELP, default: "Uses the password above"),
      "clickhouse.failure_throttle_seconds" => Words.new(title: "Report the same outage at most every", unit: "second"),
      "clickhouse.circuit_failure_threshold" => Words.new(title: "Pause ClickHouse after", unit: "failure", help: "How many requests in a row have to fail before Logister stops trying for a while."),
      "clickhouse.circuit_open_seconds" => Words.new(title: "Try ClickHouse again after", unit: "second"),

      "archive_storage.service" => Words.new(title: "Where archives are kept", options: { "local" => "Local disk", "s3" => "S3 bucket" }),
      "archive_storage.bucket" => Words.new(title: "Bucket", help: "A private bucket. Logister never makes it public."),
      "archive_storage.region" => Words.new(title: "Region", help: "The region the bucket is in."),
      "archive_storage.endpoint" => Words.new(title: "Storage address", sub: "Only for storage that isn’t Amazon S3", help: "The address of your S3-compatible storage, starting with https://.", default: "Amazon S3"),
      "archive_storage.access_key_id" => Words.new(title: "Access key ID", help: "It needs to read, write and delete objects in the bucket."),
      "archive_storage.secret_access_key" => Words.new(title: "Secret access key", help: KEPT_SECRET_HELP),
      "archive_storage.prefix" => Words.new(title: "Folder in the bucket", help: "Every archive’s name starts with this."),
      "archive_storage.force_path_style" => Words.new(title: "Put the bucket name in the path", sub: "Some S3-compatible storage needs this"),

      "github.app_id" => Words.new(title: "App ID", help: "The number on the App’s settings page in GitHub."),
      "github.private_key" => Words.new(title: "Private key", help: "The whole .pem file you generated in GitHub, including its first and last lines. #{KEPT_SECRET_HELP}"),
      "github.webhook_secret" => Words.new(title: "Webhook secret", sub: "Proves that a webhook came from GitHub", help: "The secret on the App’s settings page in GitHub. #{KEPT_SECRET_HELP}"),
      "github.app_slug" => Words.new(title: "App’s short name", sub: "The last part of the App’s address on GitHub", help: "In github.com/apps/your-app it is your-app."),
      "github.install_url" => Words.new(title: "Install address", sub: "Where people add the App to their repositories", help: "Leave it empty and Logister works it out from the App’s short name.", default: "Worked out from the short name"),
      "github.api_url" => Words.new(title: "GitHub API address", help: "Change it only for GitHub Enterprise Server."),
      "github.web_url" => Words.new(title: "GitHub address", help: "Change it only for GitHub Enterprise Server."),
      "github.api_version" => Words.new(title: "GitHub API version", help: "GitHub names its API versions by date."),
      "github.stateless_s2s_token" => Words.new(title: "Token format", sub: "Leave it on Automatic unless GitHub support asks", options: { "" => "Automatic", "enabled" => "New format", "disabled" => "Old format" }),

      "authentication.registration_mode" => Words.new(title: "Who can create an account", options: { "open" => "Anyone", "allowed_domains" => "Only certain email domains", "closed" => "Nobody new" }),
      "authentication.registration_allowed_domains" => Words.new(title: "Email domains that can sign up", sub: "Used when only certain email domains can sign up", help: "Separate them with commas. List a subdomain on its own: example.com doesn’t cover mail.example.com.", default: "None listed"),
      "authentication.turnstile_enabled" => Words.new(title: "Check sign-ups with Cloudflare Turnstile", sub: "Shown on the sign-up, sign-in and password reset pages"),
      "authentication.turnstile_site_key" => Words.new(title: "Site key", help: "From the Turnstile widget in Cloudflare."),
      "authentication.turnstile_secret_key" => Words.new(title: "Secret key", help: KEPT_SECRET_HELP),
      "authentication.public_api_rate_limit_requests" => Words.new(title: "Accepted requests", sub: "For each key and endpoint", unit: "request"),
      "authentication.public_api_auth_failure_rate_limit_requests" => Words.new(title: "Failed sign-ins", sub: "For each address that sends a wrong key", unit: "attempt"),
      "authentication.public_api_pre_auth_rate_limit_requests" => Words.new(title: "Attempts before the key is checked", sub: "For each address, across every endpoint", unit: "attempt"),
      "authentication.public_api_rate_limit_period_seconds" => Words.new(title: "How long each count lasts", sub: "All three limits count over this time", unit: "second"),

      "public_site.google_tag_id" => Words.new(title: "Google tag ID", sub: "Loads only after a visitor agrees", help: "Starts with G-. Leave it empty to run without Google Analytics."),
      "public_site.cloudflare_analytics_token" => Words.new(title: "Cloudflare Web Analytics token", sub: "Loads only after a visitor agrees", help: KEPT_SECRET_HELP),
      "public_site.analytics_enabled" => Words.new(title: "Run analytics outside production", sub: "In production, analytics run as soon as an ID or token is set"),
      "public_site.analytics_cookie_category" => Words.new(title: "Consent category for analytics", sub: "The visitor has to agree to this one", help: "The category’s short name in Probo."),
      "public_site.cookie_consent_enabled" => Words.new(title: "Show the cookie banner", sub: "Needs a banner ID and an address below"),
      "public_site.cookie_banner_id" => Words.new(title: "Banner ID", help: "The banner’s ID in Probo."),
      "public_site.cookie_banner_base_url" => Words.new(title: "Probo address", help: "Where your Probo runs, starting with https://."),
      "public_site.cookie_banner_position" => Words.new(title: "Where the banner sits", options: { "bottom-left" => "Bottom left", "bottom-right" => "Bottom right" }),
      "public_site.cookie_banner_script_url" => Words.new(title: "Banner script", help: "The address of the script that draws the banner."),
      "public_site.cookie_banner_proxy_enabled" => Words.new(title: "Send banner requests through Logister", sub: "Browsers then talk only to this Logister’s own address"),

      "observability.api_key" => Words.new(title: "Key", sub: "Lets this Logister send its errors to a project", help: "Choosing a project above creates one for you. #{KEPT_SECRET_HELP}"),
      "observability.endpoint" => Words.new(title: "Address errors are sent to", help: "Ends with /api/v1/ingest_events. Choosing a project above fills it in."),
      "observability.update_checks_enabled" => Words.new(title: "Check for a new release every day", sub: "Asks GitHub for the latest release"),
      "observability.release_repository" => Words.new(title: "Where releases come from", help: "The owner and name of a GitHub repository. Change it only if you run your own fork."),
      "observability.github_token" => Words.new(title: "GitHub token for release checks", sub: "Only for a private fork", help: KEPT_SECRET_HELP)
    }.freeze

    # Settings every process reads once, when it starts. A save applies them to
    # the process that handled it; the others keep the old value until they
    # restart. (Registry::Definition#restart_required? marks only some of them.)
    READ_AT_START = %w[
      general.public_url
      email.smtp_address email.smtp_port email.smtp_domain email.smtp_username email.smtp_password email.ses_region
      email.starttls email.open_timeout email.read_timeout
      clickhouse.url clickhouse.database clickhouse.events_table clickhouse.spans_table clickhouse.username clickhouse.password
      clickhouse.circuit_failure_threshold clickhouse.circuit_open_seconds
      authentication.public_api_rate_limit_requests authentication.public_api_rate_limit_period_seconds
      authentication.public_api_pre_auth_rate_limit_requests authentication.public_api_auth_failure_rate_limit_requests
    ].freeze

    module_function

    def for(key)
      WORDS.fetch(key.to_s)
    end

    def title(key)
      self.for(key).title
    end

    # "the password", "the SMTP server"
    def in_a_sentence(key)
      words = title(key)
      "the #{words.match?(/\A[A-Z][a-z]/) ? words.downcase_first : words}"
    end

    def list(keys)
      keys.map { |key| in_a_sentence(key) }.to_sentence(last_word_connector: " and ")
    end

    # The value in use, in words. A secret only ever says whether there is one.
    def value(entry)
      words = self.for(entry.key)
      return secret_value(entry, words) if entry.secret?

      value_words(entry.definition, entry.effective_value, words)
    end

    def value_words(definition, value, words = self.for(definition.key))
      case definition.type
      when :boolean then value ? "On" : "Off"
      when :select then words.options.fetch(value.to_s) { value.to_s }
      when :integer then with_unit(value, words.unit)
      else value.presence || words.default || "Not set"
      end
    end

    def options(definition)
      return [ [ "On", "1" ], [ "Off", "0" ] ] if definition.type == :boolean

      definition.options.map { |_label, value| [ self.for(definition.key).options.fetch(value.to_s), value.to_s ] }
    end

    def with_unit(number, unit)
      figure = ActiveSupport::NumberHelper.number_to_delimited(number)
      unit ? "#{figure} #{number.to_i == 1 ? unit : unit.pluralize}" : figure
    end

    # "5 minutes ago", or "on 12 December" once it is some days back. The server
    # doesn't know the reader's time zone, so a recent time never names a day.
    def when_words(time)
      seconds = Time.current - time
      return "just now" if seconds < 60
      return ago(seconds / 60, "minute") if seconds < 3600
      return ago(seconds / 3600, "hour") if seconds < 48 * 3600

      "on #{time.strftime(time.year == Time.current.year ? '%-d %B' : '%-d %B %Y')}"
    end

    # True when other processes go on with the old value until they restart.
    def needs_restart?(key)
      READ_AT_START.include?(key.to_s) || Registry.definition!(key).restart_required?
    end

    def ago(number, unit)
      "#{number.to_i} #{number.to_i == 1 ? unit : unit.pluralize} ago"
    end
    private_class_method :ago

    def secret_value(entry, words)
      case entry.source
      when :environment then "Set, never shown"
      when :database, :candidate then entry.effective_value.present? ? "Saved, never shown" : "Not set"
      else words.default || "Not set"
      end
    end
    private_class_method :secret_value
  end
end
