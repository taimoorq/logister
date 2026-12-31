# frozen_string_literal: true

# How a project's code is connected, for the Source code page and the Connect
# GitHub task: one state, the repositories with what stops each from being
# read, and the GitHub accounts it can use.
class ProjectSourceConnection
  # A repository on the page. `status` is :ready, :off (turned off here) or
  # :no_access (GitHub does not let Logister read it).
  Repository = Data.define(:record, :status) do
    delegate :full_name, :default_branch, :source_root, :runtime_root, to: :record

    def ready? = status == :ready
    def no_access? = status == :no_access
  end

  # A GitHub account and this project's link to it, when it has one.
  Account = Data.define(:installation, :link, :repositories) do
    delegate :account_login, :uuid, :last_repository_synced_at, :permissions, to: :installation

    def available? = installation.available?
    def linked? = link.present?
    def visible_count = installation.active_repository_count
  end

  attr_reader :project, :user

  def initialize(project:, user:)
    @project = project
    @user = user
  end

  # :unavailable       this Logister has no GitHub App, and nothing is connected
  # :not_connected     no account and no repository yet
  # :pick_repositories an account is connected, but no repository
  # :blocked           at least one repository that should be read cannot be
  # :off               every repository is turned off here
  # :connected
  def state
    @state ||= if repositories.any?
      if repositories.any?(&:no_access?) then :blocked
      elsif repositories.none?(&:ready?) then :off
      else :connected
      end
    elsif !app_configured?
      :unavailable
    elsif accounts.any?
      :pick_repositories
    else
      :not_connected
    end
  end

  # Whether this instance has the GitHub App an admin sets up once.
  def app_configured?
    return @app_configured if defined?(@app_configured)

    @app_configured = Logister::GithubAppConfig.configured?
  end

  def repositories
    @repositories ||= project.source_repositories
                             .includes(github_installation: :github_repositories, github_repository: :github_installation)
                             .order(:full_name)
                             .map { |record| Repository.new(record: record, status: status_of(record)) }
  end

  def ready_repositories
    repositories.select(&:ready?)
  end

  # The accounts linked to this project, oldest first.
  def accounts
    @accounts ||= project.project_github_installations
                         .includes(:linked_by, github_installation: [ :github_repositories, :installed_by ])
                         .order(:created_at)
                         .map { |link| account(link.github_installation, link) }
  end

  # What the task's first step offers: the project's accounts, then the ones
  # this person installed for another project.
  def choices
    @choices ||= (accounts + unlinked_installations.map { |installation| account(installation, nil) })
  end

  # One of the choices, so a task's address can never name someone else's account.
  def choice(uuid)
    choices.find { |candidate| candidate.uuid == uuid.to_s }
  end

  # What GitHub shows Logister in an account, by name.
  def visible_repositories(account)
    account.installation.github_repositories.select { |repository| repository.active? && !repository.archived? }
           .sort_by { |repository| repository.full_name.downcase }
  end

  # The repositories of this project that are read through an account.
  def repositories_through(installation)
    repositories.select { |repository| repository.record.effective_github_installation&.id == installation.id }
  end

  def last_synced_at
    accounts.filter_map(&:last_repository_synced_at).max
  end

  private

  def account(installation, link)
    Account.new(installation: installation, link: link, repositories: link ? repositories_through(installation) : [])
  end

  def unlinked_installations
    GithubInstallation.linkable_by(user)
                      .where.not(id: accounts.map { |linked| linked.installation.id })
                      .includes(:github_repositories, :installed_by)
                      .order(updated_at: :desc)
  end

  def status_of(record)
    return :off unless record.enabled?

    record.configured? && app_configured? ? :ready : :no_access
  end
end
