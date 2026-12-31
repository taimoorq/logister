# frozen_string_literal: true

# Draws a project settings page from whichever controller answers: the page's
# own address, or the action behind one of its forms when the change was
# refused. Also builds the frame of a task that starts from a settings page.
module ProjectSettingsPages
  extend ActiveSupport::Concern

  include SettingsFeedback
  include ProjectSettingsContext

  included do
    helper_method :settings_navigation
  end

  private

  def settings_navigation
    @settings_navigation ||= ProjectSettingsNavigation.new(project: @project, user: current_user, app_admin: admin_user?)
  end

  def settings_page_path(key, **options)
    settings_navigation.path_for(key, **options)
  end

  # A page's address with the rest of the query an old address came with, so a
  # link into part of a page still lands there. The query is appended as text:
  # as URL options, someone else's parameters could change where it points.
  def settings_path_with_query(key, except: nil)
    [ settings_page_path(key), request.query_parameters.except(*except).to_query.presence ].compact.join("?")
  end

  # Not found, rather than forbidden: the same answer the rest of the project
  # gives for something the person's role does not include.
  def require_settings_page!(key)
    raise ActiveRecord::RecordNotFound, "No settings page #{key} for this person" unless settings_navigation.page?(key)
  end

  def render_settings_page(key, status: :ok)
    require_settings_page!(key)
    load_project_settings_context(include: key)
    render "project_settings/#{key}", status: status
  end

  # The frame around a task: Exit goes back to the page it started from. crumbs
  # are pages between that one and the task, as [label, path] pairs.
  def settings_task_frame(title:, page:, steps: [], current: nil, crumbs: [])
    settings_page = settings_navigation.page(page)
    exit_label, exit_path = crumbs.last || [ settings_page.title, settings_page_path(page) ]

    TaskFrame.new(
      title: title,
      exit_to: exit_label,
      exit_path: exit_path,
      crumbs: [
        [ @project.name, project_path(@project) ],
        [ "Settings", settings_navigation.overview_path ],
        [ settings_page.title, settings_page_path(page) ],
        *crumbs
      ],
      steps: steps,
      current: current
    )
  end
end
