# A project's own API rate limit, which only the admins of this Logister may
# set: a one-step task, and a way back to the instance default. Every change is
# recorded for the instance's API rate limits page.
class ProjectRateLimitsController < ApplicationController
  include ProjectScope
  include ProjectSettingsPages

  RATE_LIMIT_ATTRIBUTES = InstanceConfiguration::ProjectRateLimitOverrides::COLUMNS.values.freeze

  before_action :authenticate_user!
  before_action :require_app_admin!
  before_action :set_project

  def edit
    show_limit_task
  end

  def update
    @project.assign_attributes(rate_limit_params)
    changed = (@project.changed.map(&:to_sym) & RATE_LIMIT_ATTRIBUTES).any?
    return show_limit_task(status: :unprocessable_content) unless @project.valid?
    return redirect_to(settings_limits_project_path(@project), status: :see_other, notice: "Nothing changed. The same limit still applies.") unless changed

    save_limits!
    limits = ProjectLimits.new(@project)
    if limits.own?
      flash_settings_banner("#{@project.name} has its own limit now", "#{helpers.project_limits_words(limits)} This applies to the next request.")
    else
      flash_default_banner(limits)
    end
    redirect_to settings_limits_project_path(@project), status: :see_other
  end

  # Back to the instance default.
  def destroy
    unless ProjectLimits.new(@project).own?
      return redirect_to(settings_limits_project_path(@project), status: :see_other, notice: "#{@project.name} already follows the instance default.")
    end

    @project.assign_attributes(RATE_LIMIT_ATTRIBUTES.index_with { nil })
    save_limits!
    flash_default_banner(ProjectLimits.new(@project))
    redirect_to settings_limits_project_path(@project), status: :see_other
  end

  private

  def require_app_admin!
    return if admin_user?

    redirect_to root_path, alert: "App admin access is required."
  end

  def set_project
    @project = Project.find_by!(uuid: project_uuid_param)
  end

  # The limit and the record of who changed it are saved together.
  def save_limits!
    Project.transaction do
      @project.save!
      InstanceConfiguration::ProjectRateLimitOverrides.record_change!(@project, actor: current_user, request_id: request.request_id)
    end
  end

  def flash_default_banner(limits)
    flash_settings_banner("#{@project.name} follows the instance default again", "#{helpers.project_limits_words(limits)} This applies to the next request.")
  end

  def show_limit_task(status: :ok)
    @limits = ProjectLimits.new(@project)
    @task_frame = settings_task_frame(title: "Set a limit for this project", page: :limits)
    render :edit, layout: "task", status: status
  end

  def rate_limit_params
    params.require(:project).permit(*RATE_LIMIT_ATTRIBUTES).tap do |permitted|
      RATE_LIMIT_ATTRIBUTES.each do |attribute|
        permitted[attribute] = nil if permitted.key?(attribute) && permitted[attribute].blank?
      end
    end
  end
end
