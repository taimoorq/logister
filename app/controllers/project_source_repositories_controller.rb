# One repository of a project: its own page under Source code, adding one by
# name, and removing it. The setup wizard posts to the same create and update,
# and gets its step back (see SetupWizardReturn).
class ProjectSourceRepositoriesController < ApplicationController
  include ProjectScope
  include SetupWizardReturn
  include ProjectSettingsPages

  before_action :authenticate_user!
  before_action :set_managed_project
  before_action :set_source_repository, only: [ :show, :update, :destroy ]

  def show
    show_repository
  end

  def new
    @source_repository_form = @project.source_repositories.new(provider: ProjectSourceRepository::PROVIDERS[:github], enabled: true)
    show_add_task
  end

  def create
    result = ProjectSourceRepositoryConnector.new(project: @project, attributes: source_repository_params).build
    @source_repository_form = result.source_repository

    if !result.rejected? && @source_repository_form.save
      return redirect_to(setup_return_path, notice: "Source repository connected.") if setup_return_path

      flash_settings_banner(*added_words(@source_repository_form))
      redirect_to settings_page_path(:source), status: :see_other
    else
      return if render_setup_return_with_errors(repository_errors(@source_repository_form))

      show_add_task(status: :unprocessable_content)
    end
  end

  def update
    result = ProjectSourceRepositoryConnector.new(
      project: @project, source_repository: @source_repository, attributes: source_repository_params
    ).build
    @source_repository = result.source_repository
    saved = !result.rejected? && @source_repository.save
    return answer_switch(saved) if switch_only?

    if saved
      return redirect_to(setup_return_path, notice: "Source repository updated.") if setup_return_path

      flash_settings_banner("#{@source_repository.repo_name} is saved", "Stack frames use these paths from now on, in issues you already have too.")
      redirect_to settings_source_repository_project_path(@project, @source_repository), status: :see_other
    else
      @source_repository_form = @source_repository
      return if render_setup_return_with_errors(repository_errors(@source_repository))

      show_repository(status: :unprocessable_content)
    end
  end

  def destroy
    @source_repository.destroy!
    flash_settings_banner("#{@source_repository.full_name} is no longer connected",
                          "Its stack frames don’t open on GitHub any more. Nothing changed there, and you can add it back.")
    redirect_to settings_page_path(:source), status: :see_other
  end

  private

  # The project's own address and the repository's share this controller, so the
  # repository's is named repository_uuid there.
  def set_source_repository
    @source_repository = @project.source_repositories.find_by!(uuid: params[:repository_uuid] || params[:uuid])
  end

  def source_repository_params
    params.require(:project_source_repository).permit(
      :provider,
      :github_repository_id,
      :full_name,
      :default_branch,
      :runtime_root,
      :source_root,
      :enabled
    ).tap do |permitted|
      permitted[:enabled] = ActiveModel::Type::Boolean.new.cast(permitted[:enabled]) if permitted.key?(:enabled)
    end
  end

  # The switch on the repository's page sends nothing else.
  def switch_only?
    source_repository_params.keys == [ "enabled" ]
  end

  def answer_switch(saved)
    row = helpers.dom_id(@source_repository, :enabled)
    location = settings_source_repository_project_path(@project, @source_repository)
    if saved
      render_settings_saved(row, @source_repository.enabled? ? "Saved. Stack frames open in it again" : "Saved. Stack frames no longer open in it", fallback_location: location)
    else
      render_settings_not_saved(row, "Not saved. #{repository_errors(@source_repository)}. Fix the fields above first.", fallback_location: location)
    end
  end

  def show_repository(status: :ok)
    @source_connection = ProjectSourceConnection.new(project: @project, user: current_user)
    saved = @source_connection.repositories.find { |repository| repository.record.id == @source_repository.id }
    @repository_view = ProjectSourceConnection::Repository.new(record: @source_repository, status: saved.status)
    @deployment_count = @source_repository.deployments.count
    render :show, status: status
  end

  def show_add_task(status: :ok)
    @task_frame = settings_task_frame(title: "Add a repository by name", page: :source)
    render :new, layout: "task", status: status
  end

  def added_words(repository)
    if repository.configured?
      helpers.source_connected_words([ repository ])
    else
      [ "#{repository.full_name} is added",
        "Stack frames open in it once GitHub lets Logister read it. Connect the account that has it, then pick it there." ]
    end
  end

  def repository_errors(repository)
    repository.errors.full_messages.to_sentence.presence || "The repository could not be connected."
  end
end
