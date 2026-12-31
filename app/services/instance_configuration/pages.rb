# frozen_string_literal: true

module InstanceConfiguration
  # The pages of instance settings and the registry settings each one holds.
  # The registry still groups settings by its nine sections, because that is the
  # unit a save validates and a check tests. A page is how an administrator
  # finds them, so a few settings sit on a different page from their section:
  # the sender address is on Email, and the API rate limits have their own page.
  class Pages
    Page = Data.define(:key, :slug, :group, :title, :check_section) do
      # Registry keys of the settings on this page, in registry order.
      def setting_keys
        Registry.definitions.filter_map { |definition| definition.key if Pages.key_for_setting(definition.key) == key }
      end

      def definitions
        setting_keys.map { |setting_key| Registry.definition!(setting_key) }
      end

      def entries(overrides: {})
        setting_keys.map { |setting_key| InstanceConfiguration.entry(setting_key, overrides: overrides) }
      end

      # Registry sections a save of this page writes to.
      def section_keys
        definitions.map(&:section).uniq
      end
    end

    # check_section names the registry section whose check covers the page.
    ALL = [
      Page.new(key: :instance, slug: "instance", group: "Essentials", title: "Instance", check_section: "general"),
      Page.new(key: :jobs, slug: "jobs", group: "Essentials", title: "Background jobs", check_section: "background_jobs"),
      Page.new(key: :users, slug: "users", group: "People & access", title: "Users", check_section: nil),
      Page.new(key: :sign_up, slug: "sign-up", group: "People & access", title: "Sign-up & protection", check_section: "authentication"),
      Page.new(key: :email, slug: "email", group: "People & access", title: "Email", check_section: "email"),
      Page.new(key: :analytics, slug: "analytics", group: "Data", title: "Analytics store", check_section: "clickhouse"),
      Page.new(key: :archive_storage, slug: "archive-storage", group: "Data", title: "Archive storage", check_section: "archive_storage"),
      Page.new(key: :rate_limits, slug: "rate-limits", group: "Data", title: "API rate limits", check_section: "authentication"),
      Page.new(key: :github, slug: "github", group: "Connected to", title: "GitHub App", check_section: "github"),
      Page.new(key: :site, slug: "site", group: "Operations", title: "Public site", check_section: "public_site"),
      Page.new(key: :monitoring, slug: "monitoring", group: "Operations", title: "Self-monitoring & updates", check_section: "observability")
    ].freeze

    # The page that takes over each registry section's address.
    SECTION_PAGES = {
      "general" => :instance,
      "background_jobs" => :jobs,
      "email" => :email,
      "clickhouse" => :analytics,
      "archive_storage" => :archive_storage,
      "github" => :github,
      "authentication" => :sign_up,
      "public_site" => :site,
      "observability" => :monitoring
    }.freeze

    # Settings that sit on a different page from the rest of their section.
    RELOCATED_SETTINGS = {
      "general.email_from" => :email,
      "authentication.public_api_rate_limit_requests" => :rate_limits,
      "authentication.public_api_rate_limit_period_seconds" => :rate_limits,
      "authentication.public_api_pre_auth_rate_limit_requests" => :rate_limits,
      "authentication.public_api_auth_failure_rate_limit_requests" => :rate_limits
    }.freeze

    class << self
      def all
        ALL
      end

      def find(key)
        normalized = key.to_s.tr("-", "_").to_sym
        all.find { |page| page.key == normalized }
      end

      def find!(key)
        find(key) || raise(KeyError, "Unknown instance settings page: #{key.inspect}")
      end

      # Where an old /admin/installation/:section address now lives.
      def for_section(section_key)
        page_key = SECTION_PAGES[section_key.to_s.tr("-", "_")]
        page_key && find!(page_key)
      end

      def for_setting(setting_key)
        find!(key_for_setting(setting_key))
      end

      def key_for_setting(setting_key)
        RELOCATED_SETTINGS[setting_key.to_s] || SECTION_PAGES.fetch(Registry.definition!(setting_key).section)
      end
    end
  end
end
