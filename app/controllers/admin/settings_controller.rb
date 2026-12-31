# frozen_string_literal: true

# What every instance settings screen shares: administrators only (from
# Admin::BaseController), the navigation, and the claim. An installation nobody
# has claimed yet belongs to the first administrator who opens its settings.
class Admin::SettingsController < Admin::BaseController
  include SettingsFeedback

  AREA = "Instance settings"

  PAGE_ICONS = {
    instance: :home, jobs: :setup, users: :users, sign_up: :shield, email: :mail, analytics: :data,
    archive_storage: :archive, rate_limits: :performance, github: :source_code, site: :external, monitoring: :monitors
  }.freeze

  before_action :claim_installation

  helper_method :instance_overview, :instance_navigation, :instance_page_path

  private

  def claim_installation
    Installation.current.claim!(current_user)
  end

  def instance_overview
    @instance_overview ||= InstanceSettingsOverview.new
  end

  # The page this screen belongs to in the side navigation.
  def current_page_key
    :overview
  end

  def instance_navigation
    @instance_navigation ||= SettingsNavigation.new(
      label: AREA,
      overview_path: admin_root_path,
      current: current_page_key,
      groups: instance_overview.groups.map do |group|
        SettingsNavigation.group(group.title, group.pages.map { |page| navigation_item(page) })
      end
    )
  end

  def navigation_item(page)
    SettingsNavigation.item(page.key, page.title, instance_page_path(page.key),
                            icon: PAGE_ICONS.fetch(page.key), attention: page.state == :needs_a_look)
  end

  def instance_page_path(key, **options)
    return admin_users_path(**options) if key.to_sym == :users

    admin_settings_page_path(InstanceConfiguration::Pages.find!(key).slug, **options)
  end
end
