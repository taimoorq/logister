# frozen_string_literal: true

# The pages of a project's settings: what each is called, where it lives and
# who may open it. The side navigation, the overview, each page's own check and
# the old ?section= links all read it, so they cannot disagree.
#
# It asks the database nothing beyond the person's role on the project.
class ProjectSettingsNavigation
  GROUPS = {
    project: "Project",
    connected: "Connected to",
    data: "Data",
    personal: "Only you",
    admins: "Logister admins"
  }.freeze

  # In display order. `access` is who may open the page: everyone with the
  # project, the people who manage it, or the admins of this Logister.
  PAGES = [
    { key: :general, group: :project, title: "General", icon: :settings, access: :everyone },
    { key: :people, group: :project, title: "People", icon: :team, access: :managers },
    { key: :keys, group: :project, title: "API keys", icon: :key, access: :managers },
    { key: :source, group: :connected, title: "Source code", icon: :source_code, access: :managers },
    { key: :store, group: :connected, title: nil, icon: :external, access: :managers },
    { key: :links, group: :connected, title: "Linked projects", icon: :integrations, access: :managers },
    { key: :data, group: :data, title: "Storage & retention", icon: :data, access: :managers },
    { key: :notifications, group: :personal, title: "My notifications", icon: :notifications, access: :everyone },
    { key: :limits, group: :admins, title: "Rate limits", icon: :shield, access: :instance_admins }
  ].freeze

  # The store or host page a project type gets. `recommended` marks the ones
  # worth a next step; the Cloudflare Pages connection only stores identifiers
  # for an importer that does not run yet.
  STORES = {
    "ios" => { title: "App Store", provider: :app_store_connect, recommended: true },
    "android" => { title: "Google Play", provider: :google_play, recommended: true },
    "cloudflare_pages" => { title: "Cloudflare Pages", provider: :cloudflare_pages, recommended: false }
  }.freeze

  # Where each ?section= of the old single settings address went.
  LEGACY_SECTIONS = {
    "general" => :general,
    "danger" => :general,
    "team" => :people,
    "integrations" => :source,
    "connections" => :links,
    "data" => :data,
    "notifications" => :notifications,
    "admin" => :limits
  }.freeze

  Page = Data.define(:key, :group, :title, :icon)

  attr_reader :project, :user

  def initialize(project:, user:, app_admin: false)
    @project = project
    @user = user
    @app_admin = app_admin
  end

  # Every page the person may open, in display order.
  def pages
    @pages ||= PAGES.filter_map do |page|
      next unless allowed?(page.fetch(:access))

      title = page.fetch(:title) || store&.fetch(:title)
      Page.new(key: page.fetch(:key), group: page.fetch(:group), title: title, icon: page.fetch(:icon)) if title
    end
  end

  def page(key)
    pages.find { |page| page.key == key.to_sym }
  end

  def page?(key)
    page(key).present?
  end

  # The page an old ?section= link opens. Someone who may not open that page
  # gets General, as before.
  def page_for_section(section)
    key = LEGACY_SECTIONS.fetch(section.to_s, :general)
    page?(key) ? key : :general
  end

  def path_for(key, **options)
    Rails.application.routes.url_helpers.public_send(:"settings_#{key}_project_path", project, **options)
  end

  def overview_path
    Rails.application.routes.url_helpers.settings_project_path(project)
  end

  # What the settings frame draws. current is a page's key.
  def frame(current: SettingsNavigation::OVERVIEW_KEY)
    groups = pages.group_by(&:group).map do |group, group_pages|
      items = group_pages.map { |page| SettingsNavigation.item(page.key, page.title, path_for(page.key), icon: page.icon) }
      SettingsNavigation.group(GROUPS.fetch(group), items)
    end

    SettingsNavigation.new(
      label: "Settings",
      aria_label: "Project settings",
      overview_path: overview_path,
      groups: groups,
      current: current
    )
  end

  def store
    STORES[project.integration_kind]
  end

  def owner?
    project.owned_by?(user)
  end

  def manager?
    return @manager if defined?(@manager)

    @manager = project.managed_by?(user)
  end

  def instance_admin?
    @app_admin
  end

  private

  def allowed?(access)
    case access
    when :managers then manager?
    when :instance_admins then instance_admin?
    else true
    end
  end
end
