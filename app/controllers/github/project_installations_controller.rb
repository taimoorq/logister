# frozen_string_literal: true

module Github
  class ProjectInstallationsController < ApplicationController
    include ProjectScope
    include SetupWizardReturn
    include ProjectSettingsPages

    before_action :authenticate_user!
    before_action :set_managed_project

    def create
      installation = GithubInstallation.linkable_by(current_user).find_by!(uuid: installation_uuid_param)
      @project.project_github_installations.find_or_create_by!(github_installation: installation) do |link|
        link.linked_by = current_user
      end

      redirect_to (setup_return_path || settings_source_project_path(@project, anchor: "source-repositories")),
                  notice: "#{installation.account_login} GitHub App installation linked to this project."
    end

    # The page's dialog lists the repositories that leave with the account, and
    # sends with_repositories. Anything else is refused while some are connected.
    def destroy
      link = @project.project_github_installations.includes(:github_installation).find_by!(uuid: params[:uuid])
      installation = link.github_installation
      repositories = repositories_through(installation)

      if repositories.exists? && params[:with_repositories] != "1"
        redirect_to settings_source_project_path(@project), status: :see_other,
                    alert: "#{installation.account_login} is still connected. Remove its repositories from this project first, or use Disconnect on this page."
        return
      end

      ProjectGithubInstallation.transaction do
        repositories.destroy_all
        link.destroy!
      end
      flash_settings_banner("#{installation.account_login} is disconnected from #{@project.name}",
                            "Nothing changed on GitHub. You can connect it again whenever you like.")
      redirect_to settings_source_project_path(@project), status: :see_other
    end

    private

    def repositories_through(installation)
      @project.source_repositories.where(github_installation: installation).or(
        @project.source_repositories.where(github_repository_id: installation.github_repositories.select(:id))
      )
    end

    def installation_uuid_param
      params.require(:github_installation).fetch(:uuid)
    end
  end
end
