# frozen_string_literal: true

# A project's connection to the store or host it ships through: App Store
# Connect, Google Play or Cloudflare Pages, by project type. The page and the
# Connect task read the fields, the state and the last import from here.
class ProjectStoreConnection
  # One thing the store needs. `optional` ones may stay empty.
  Field = Data.define(:name, :label, :placeholder, :help, :optional)

  def self.field(name, label, placeholder, help, optional: false)
    Field.new(name: name, label: label, placeholder: placeholder, help: help, optional: optional)
  end

  FIELDS = {
    "app_store_connect" => [
      field(:external_project_id, "Bundle identifier", "com.acme.shop", "The app’s identifier in Xcode and App Store Connect."),
      field(:account_id, "Issuer ID", "69a6de7e-…", "In App Store Connect, under Users and Access › Integrations."),
      field(:external_project_name, "Key ID", "ABC123DEFG", "The short code beside the key you created there."),
      field(:credential_reference, "Name of the server variable with the key", "LOGISTER_INTEGRATION_APP_STORE_CONNECT_KEY", nil)
    ],
    "google_play" => [
      field(:external_project_id, "Package name", "com.acme.shop", "The app’s identifier in the Play Console."),
      field(:credential_reference, "Name of the server variable with the key", "LOGISTER_INTEGRATION_GOOGLE_PLAY_CREDENTIALS", nil)
    ],
    "cloudflare_pages" => [
      field(:account_id, "Cloudflare account ID", "a1b2c3d4e5f6", "On the overview page of the account in Cloudflare."),
      field(:external_project_name, "Pages project name", "marketing-site", "As it is called under Workers & Pages."),
      field(:external_project_id, "Pages project ID", nil, "Only if you know it.", optional: true),
      field(:credential_reference, "Name of the server variable with the token", "CLOUDFLARE_API_TOKEN", nil, optional: true)
    ]
  }.freeze

  TRACKS = %w[internal closed open production].freeze

  attr_reader :project, :setting

  def initialize(project:, setting: nil)
    @project = project
    @setting = setting || ProjectIntegrationSetting.for(project: project, provider: provider)
  end

  def provider
    ProjectSettingsNavigation::STORES.fetch(project.integration_kind).fetch(:provider).to_s
  end

  def title
    ProjectSettingsNavigation::STORES.fetch(project.integration_kind).fetch(:title)
  end

  def fields
    FIELDS.fetch(provider)
  end

  # Whether Logister imports anything from here. The Cloudflare Pages importer
  # does not run yet, so its page must not promise one.
  def importer?
    provider != "cloudflare_pages"
  end

  def tracks?
    provider == "google_play"
  end

  def tracks
    Array(setting.metadata["track_allowlist"]) & TRACKS
  end

  # :not_connected  nothing saved
  # :off            saved, and importing is turned off
  # :incomplete     turned on without everything it needs
  # :failing        the last import failed
  # :waiting        connected, and nothing has been imported yet
  # :connected
  def state
    if !saved? then :not_connected
    elsif !setting.enabled_was then :off
    elsif !setting.configured? then :incomplete
    elsif importer? && last_error then :failing
    elsif importer? && last_imported_at.nil? then :waiting
    else :connected
    end
  end

  def saved?
    setting.persisted?
  end

  def importable?
    importer? && saved? && setting.configured?
  end

  def last_imported_at
    setting.last_imported_at
  end

  # Written for display by the importers, which never store a credential.
  def last_error
    setting.metadata["last_error"].to_h["message"].presence
  end

  def reporting
    setting.metadata["reporting"].to_h
  end
end
