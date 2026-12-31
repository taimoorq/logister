# frozen_string_literal: true

# Saves the second step of the Connect GitHub task: links the account to the
# project when it is not linked yet, and connects the repositories that were
# picked. All of it is saved or none of it.
class ProjectSourceConnector
  Result = Data.define(:repositories, :error) do
    def saved? = error.nil?
  end

  def initialize(project:, installation:, repository_ids:, actor:)
    @project = project
    @installation = installation
    @repository_ids = Array(repository_ids).map(&:to_s).compact_blank.uniq
    @actor = actor
  end

  def call
    return failure("Pick at least one repository.") if @repository_ids.empty?
    return failure("GitHub no longer lets Logister read #{@installation.account_login}.") unless @installation.available?

    picked = @installation.github_repositories.active.where(id: @repository_ids).order(:full_name).to_a
    return failure("GitHub no longer shows one of them to Logister. Sync from GitHub, then pick again.") if picked.size != @repository_ids.size

    connected = []
    ProjectSourceRepository.transaction do
      @project.project_github_installations.find_or_create_by!(github_installation: @installation) { |link| link.linked_by = @actor }
      connected = picked.map { |github_repository| connect!(github_repository) }
    end
    Result.new(repositories: connected, error: nil)
  rescue ActiveRecord::RecordInvalid => error
    failure(error.record.errors.full_messages.to_sentence)
  end

  private

  def connect!(github_repository)
    result = ProjectSourceRepositoryConnector.new(
      project: @project,
      attributes: { provider: ProjectSourceRepository::PROVIDERS[:github], github_repository_id: github_repository.id, enabled: true }
    ).build
    raise ActiveRecord::RecordInvalid.new(result.source_repository) if result.rejected?

    result.source_repository.tap(&:save!)
  end

  def failure(message)
    Result.new(repositories: [], error: message)
  end
end
