# The projects this one exchanges requests with: the page that lists them in
# both directions, the switch that turns related requests on, the two-step task
# that links a project, and unlinking one.
class ProjectLinksController < ApplicationController
  include ProjectScope
  include SetupWizardReturn
  include ProjectSettingsPages

  STEPS = [
    TaskFrame.step(:project, "Choose project"),
    TaskFrame.step(:environments, "Match environments")
  ].freeze

  before_action :authenticate_user!
  before_action :set_managed_project

  def index
    # The picker used to be on this page, with the chosen project in the address.
    if params[:peer_project_uuid].present?
      return redirect_to(settings_links_new_environments_project_path(@project, **picked_params.to_h.symbolize_keys))
    end

    @connections = ProjectConnections.new(project: @project, user: current_user)
  end

  # The page's address before the project settings had one address per page.
  def moved
    redirect_to settings_path_with_query(:links), status: :moved_permanently
  end

  def new
    @connection = build_connection
    show_step(:project)
  end

  def environments
    @connection = build_connection
    # Rejects a project the person may not link before anything is drawn.
    return redirect_to(settings_links_new_project_path(@project, **picked_params.to_h.symbolize_keys)) unless @connection.peer

    show_step(:environments)
  end

  def create
    @connection = build_connection
    if @connection.save
      title = "#{@connection.source.name} is linked to #{@connection.target.name}"
      return redirect_to(setup_return_path, status: :see_other, notice: "#{title}.") if setup_return_path

      flash_settings_banner(title, linked_detail)
      redirect_to settings_links_project_path(@project), status: :see_other
    else
      show_step(@connection.peer ? :environments : :project, status: :unprocessable_content)
    end
  end

  def update
    @project.update!(cross_project_correlations_enabled: ActiveModel::Type::Boolean.new.cast(params[:enabled]))
    render_settings_saved(
      "related_requests",
      @project.cross_project_correlations_enabled? ? "Saved. Related requests are on for #{@project.name}" : "Saved. Related requests are off for #{@project.name}",
      fallback_location: settings_links_project_path(@project)
    )
  end

  def destroy
    link = ProjectLink.touching(@project).find_by!(uuid: params[:uuid])
    peer = link.source_project_id == @project.id ? link.target_project : link.source_project
    link.disconnect!(actor: current_user)
    flash_settings_banner("#{peer.name} is no longer linked to #{@project.name}",
                          "Their issues stop showing each other’s requests. Both projects keep their data, and you can link them again.")
    redirect_to settings_links_project_path(@project), status: :see_other
  end

  private

  def picked_params
    params.permit(:direction, :peer_project_uuid, :setup_return)
  end

  def build_connection
    attributes = params.permit(:direction, :peer_project_uuid, :source_environment, :target_environment,
      :custom_source_environment, :custom_target_environment).to_h.symbolize_keys.compact_blank
    # Honor forms opened before the new app/backend picker was deployed.
    if params[:target_project_uuid].present? && attributes[:peer_project_uuid].blank?
      attributes.merge!(direction: "outgoing", peer_project_uuid: params[:target_project_uuid])
    end
    ProjectConnectionForm.new(project: @project, actor: current_user, **attributes)
  end

  def show_step(step, status: :ok)
    if step == :environments
      @source_environment_groups = @connection.environment_groups(@connection.source)
      @target_environment_groups = @connection.environment_groups(@connection.target)
    end
    @task_frame = link_frame(step)
    render step == :environments ? :environments : :new, layout: "task", status: status
  end

  # Someone who came from Setup leaves back to it.
  def link_frame(step)
    return settings_task_frame(title: "Link a project", page: :links, steps: STEPS, current: step) unless setup_return_path

    TaskFrame.new(title: "Link a project", exit_to: "Setup", exit_path: setup_return_path, steps: STEPS, current: step,
                  crumbs: [ [ @project.name, project_path(@project) ], [ "Setup", setup_return_path ] ])
  end

  # What happens next depends on whether both sides look for related requests.
  def linked_detail
    unless ProjectCorrelationPolicy.instance_enabled?
      return "Issues show each other’s requests once an admin of this Logister turns related requests on."
    end

    off = [ @connection.source, @connection.target ].reject(&:cross_project_correlations_enabled?).map(&:name)
    return "New and existing issues in both projects show the matching request from the other." if off.empty?

    "Next, turn on Find related requests in #{off.to_sentence}. Issues show the matching request when it is on in both."
  end
end
