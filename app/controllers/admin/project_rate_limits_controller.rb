# frozen_string_literal: true

# Opens the settings page where one project's own limit is set. An administrator
# can open it for any project, member or not.
class Admin::ProjectRateLimitsController < Admin::SettingsController
  def show
    project = Project.find_by!(uuid: params[:project_uuid])
    redirect_to helpers.project_rate_limit_page_path(project)
  end
end
