# frozen_string_literal: true

# The Connect GitHub task: choose the account that has the code, pick
# repositories, then an optional look at paths. Nothing is saved before the
# second step's button; from then on the repositories are connected.
class ProjectSourceConnectionsController < ApplicationController
  include ProjectScope
  include ProjectSettingsPages

  STEPS = [
    TaskFrame.step(:account, "Choose account"),
    TaskFrame.step(:repositories, "Pick repositories"),
    TaskFrame.step(:paths, "Check paths", note: "Optional")
  ].freeze
  SYNC_ERRORS = [
    Github::InstallationSync::Error, Github::InstallationRepositoriesClient::Error, Github::InstallationToken::Error
  ].freeze

  layout "task"

  before_action :authenticate_user!
  before_action :set_managed_project
  before_action :load_source_connection
  before_action :require_github_app
  before_action :require_account, only: [ :repositories, :connect, :sync ]

  def account
    @task_frame = connect_frame(:account)
    # The address holds a signed note of who started this and for which project,
    # so GitHub can bring them back to the next step.
    @install_url = Logister::GithubAppConfig.install_url(user: current_user, project: @project)
  end

  def repositories
    show_repositories
  end

  def connect
    result = ProjectSourceConnector.new(
      project: @project, installation: @account.installation, repository_ids: picked_ids, actor: current_user
    ).call
    unless result.saved?
      @connect_error = result.error
      load_source_connection
      require_account
      return if performed?

      return show_repositories(status: :unprocessable_content)
    end

    flash_connected(result.repositories)
    redirect_to settings_source_connect_paths_project_path(@project, repositories: result.repositories.map(&:uuid)), status: :see_other
  end

  # Asks GitHub for the account's repositories again. What was already picked
  # travels in the address, so it is still ticked afterwards.
  def sync
    Github::InstallationSync.resync(installation: @account.installation)
    redirect_to repositories_step_path, status: :see_other, notice: "Synced with GitHub. The list below is up to date."
  rescue *SYNC_ERRORS => error
    Rails.logger.warn("GitHub installation sync failed: #{error.class} #{error.message}")
    redirect_to repositories_step_path, status: :see_other,
                alert: "GitHub didn’t answer, so the list was not refreshed. Nothing was connected. Try again in a minute."
  end

  def paths
    @repositories = connected_repositories
    return redirect_to(settings_page_path(:source)) if @repositories.empty?

    # Whichever way they leave this step, the next page says what is connected.
    flash.keep(:settings_banner)
    @task_frame = connect_frame(:paths)
  end

  def save_paths
    @repositories = connected_repositories
    return redirect_to(settings_page_path(:source), status: :see_other) if @repositories.empty?

    @repositories.each { |repository| repository.assign_attributes(path_params(repository)) }
    if @repositories.map(&:valid?).all?
      ProjectSourceRepository.transaction { @repositories.each(&:save!) }
      flash_connected(@repositories)
      redirect_to settings_page_path(:source), status: :see_other
    else
      flash.keep(:settings_banner)
      @task_frame = connect_frame(:paths)
      render :paths, status: :unprocessable_content
    end
  end

  private

  def load_source_connection
    @source_connection = ProjectSourceConnection.new(project: @project, user: current_user)
  end

  # The page says who can set GitHub up; the task could not go anywhere.
  def require_github_app
    redirect_to settings_page_path(:source), status: :see_other unless @source_connection.app_configured?
  end

  def require_account
    @account = @source_connection.choice(params[:account])
    redirect_to settings_source_connect_project_path(@project), status: :see_other unless @account&.available?
  end

  def show_repositories(status: :ok)
    @picked = picked_ids
    @visible_repositories = @source_connection.visible_repositories(@account)
    @connected_ids = @source_connection.repositories.filter_map { |repository| repository.record.github_repository_id }
    @task_frame = connect_frame(:repositories)
    render :repositories, status: status
  end

  def picked_ids
    Array(params[:repository_ids]).grep(String).compact_blank.uniq
  end

  def repositories_step_path
    settings_source_connect_repositories_project_path(@project, account: @account.uuid, repository_ids: picked_ids.presence)
  end

  def connected_repositories
    uuids = Array(params[:repositories].respond_to?(:keys) ? params[:repositories].keys : params[:repositories]).grep(String)
    @project.source_repositories.where(uuid: uuids).order(:full_name).to_a
  end

  def path_params(repository)
    params.require(:repositories).fetch(repository.uuid, ActionController::Parameters.new)
          .permit(:default_branch, :runtime_root, :source_root)
  end

  def flash_connected(repositories)
    title, detail = helpers.source_connected_words(repositories)
    flash_settings_banner(title, detail)
  end

  def connect_frame(step)
    settings_task_frame(title: "Connect GitHub", page: :source, steps: STEPS, current: step)
  end
end
