# frozen_string_literal: true

# Chooses the project that gets this Logister's own errors. The choice saves at
# once and answers in its row. A project's own setup guide sends the same choice
# with answer=page and is taken to the page instead.
class Admin::SelfMonitoringProjectsController < Admin::SettingsController
  ROW = "self_monitoring_project"

  def update
    project = Project.active.where(integration_kind: "ruby").find_by(uuid: params[:project_uuid])
    return not_saved("Not saved. Choose a Ruby project that isn’t archived.") unless project

    status = Logister::SelfMonitoringConnector.call(project: project, actor: current_user).status
    if status.connected?
      saved("Saved", "#{project.name} gets this Logister’s errors once the worker processes restart.")
    else
      saved("Saved, but not connected yet", helpers.self_monitoring_problem_words(status))
    end
  rescue ArgumentError, ActiveRecord::RecordInvalid
    not_saved("Not saved. #{project&.name || 'That project'} can’t receive this Logister’s errors. Choose another project.")
  end

  private

  def saved(title, detail)
    if params[:answer] == "page"
      flash_settings_banner(title, detail)
      redirect_to instance_page_path(:monitoring), status: :see_other
    else
      render_settings_saved(ROW, "#{title}. #{detail}", fallback_location: instance_page_path(:monitoring))
    end
  end

  def not_saved(message)
    return redirect_to(instance_page_path(:monitoring), alert: message, status: :see_other) if params[:answer] == "page"

    render_settings_not_saved(ROW, message, fallback_location: instance_page_path(:monitoring))
  end
end
