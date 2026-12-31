# frozen_string_literal: true

# The pages of a project's settings: the overview, then one address per page.
# What each page changes is saved by that resource's own controller, which
# draws the same page again when a change is refused (see ProjectSettingsPages).
class ProjectSettingsController < ApplicationController
  include ProjectScope
  include ProjectSettingsPages

  before_action :authenticate_user!
  before_action :set_settings_project

  def show
    return redirect_to(legacy_section_location) if params.key?(:section)

    @overview = ProjectSettingsOverview.new(project: @project, user: current_user, navigation: settings_navigation)
  end

  def general = render_settings_page(:general)
  def people = render_settings_page(:people)
  def keys = render_settings_page(:keys)
  def source = render_settings_page(:source)

  def source_access
    require_settings_page!(:source)
    load_project_settings_context(include: :source)
  end

  def store = render_settings_page(:store)
  def notifications = render_settings_page(:notifications)
  def limits = render_settings_page(:limits)

  def data
    return redirect_to(archives_project_path(@project, legacy_archive_search_params)) if legacy_archive_search?

    # Coverage and the archive runs used to be tabs of this address.
    case params[:archive_path]
    when "coverage" then return redirect_to(settings_data_coverage_project_path(@project)) if settings_navigation.page?(:data)
    when "catalog" then return redirect_to(settings_data_archives_project_path(@project, **archive_run_filters)) if settings_navigation.page?(:data)
    end

    render_settings_page(:data)
  end

  def data_coverage
    require_settings_page!(:data)
    load_project_settings_context(include: :data)
  end

  def data_archives
    require_settings_page!(:data)
    load_project_settings_context(include: :archive_runs)
  end

  private

  # Every settings page used to be ?section= of this one address.
  def legacy_section_location
    settings_path_with_query(settings_navigation.page_for_section(params[:section]), except: "section")
  end

  def archive_run_filters
    params.permit(:archive_scope, :archive_status, :archive_object_archive_id, :archive_object_page).to_h.symbolize_keys
  end

  # Archive search left settings for Explore › Archives.
  def legacy_archive_search?
    settings_navigation.page?(:data) && params[:archive_path].in?(%w[search_archives investigations])
  end

  def legacy_archive_search_params
    raw_search = params[:archive_search]
    return {} unless raw_search.respond_to?(:permit)

    {
      archive_search: raw_search.permit(*ProjectArchiveInvestigationSearch::SEARCH_FIELDS).to_h
    }
  end

  # An instance admin can open the settings of any project.
  def set_settings_project
    projects = admin_user? ? Project : current_user.accessible_projects
    @project = projects.find_by!(uuid: project_uuid_param)
  end
end
