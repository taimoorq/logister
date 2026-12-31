# frozen_string_literal: true

# The "Delete project" task: what stops, what is deleted and what stays, then a
# button that needs the project's slug typed. Deleting itself runs in the
# background as a purge, which has its own page (ProjectPurgesController).
class ProjectDeletionsController < ApplicationController
  include ProjectScope
  include ProjectSettingsPages

  layout "task"

  before_action :authenticate_user!
  before_action :set_owned_project
  before_action :open_running_deletion

  def new
    prepare_task
  end

  def create
    prepare_task
    unless @summary.confirmed_by?(params[:confirmation])
      @refused = true
      return render :new, status: :unprocessable_content
    end

    purge = Logister::ProjectPurgeRequest.new(project: @project, requested_by: current_user).call
    redirect_to project_purge_path(purge), status: :see_other
  rescue ActiveRecord::RecordInvalid => error
    @failure = error.record.errors.full_messages.to_sentence
    render :new, status: :unprocessable_content
  end

  private

  def prepare_task
    @summary = ProjectDeletionSummary.new(project: @project)
    @task_frame = settings_task_frame(title: "Delete project", page: :general)
  end

  # Asking twice shows the deletion that is already running.
  def open_running_deletion
    return unless @project.purge_pending?

    purge = @project.project_purges.recent_first.first
    redirect_to purge ? project_purge_path(purge) : settings_general_project_path(@project), status: :see_other
  end
end
