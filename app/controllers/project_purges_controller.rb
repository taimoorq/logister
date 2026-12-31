# frozen_string_literal: true

# What happens after "Delete project": the stages of the deletion and a way to
# continue one that stopped. Its address is the purge's own, because the
# project's row is gone before the last stage runs.
class ProjectPurgesController < ApplicationController
  # The page checks for news every few seconds, for about ten minutes.
  REFRESH_INTERVAL = 5_000
  MAX_REFRESHES = 120

  before_action :authenticate_user!
  before_action :set_purge

  def show
    @progress = ProjectDeletionProgress.new(purge: @purge)
    @attempt = params[:attempt].to_i.clamp(0, MAX_REFRESHES)
    render partial: "project_purges/progress", locals: { purge: @purge, progress: @progress, attempt: @attempt } if turbo_frame_request?
  end

  def retry
    Logister::ProjectPurgeResume.new(project_purge: @purge, actor: current_user).call
    redirect_to project_purge_path(@purge), status: :see_other,
                notice: "Deletion of #{@purge.project_name} continues from the stage where it stopped."
  end

  private

  def set_purge
    @purge = ProjectPurge.find_by(id: params[:id])
    head :not_found unless @purge&.accessible_to?(current_user)
  end
end
