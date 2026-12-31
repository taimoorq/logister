# frozen_string_literal: true

module Github
  class SetupController < ApplicationController
    before_action :authenticate_user!

    def show
      return redirect_to(projects_path, alert: "Missing GitHub installation id.") if params[:installation_id].blank?

      result = InstallationSync.from_setup(
        installation_id: params[:installation_id],
        installed_by: current_user,
        state_verified: setup_state.present?
      )
      project = setup_project
      link_installation_to_project(project, result.installation) if project

      redirect_to setup_redirect_path(project, result.installation),
                  notice: setup_notice(result, project)
    rescue InstallationSync::OwnershipError => error
      Rails.logger.warn("GitHub setup refused: #{error.message}")
      redirect_to projects_path,
                  alert: "GitHub App setup could not be verified, so nothing was connected. Start again from Source code in your project's settings."
    rescue InstallationSync::Error, AppClient::Error, AppJwt::NotConfigured,
           InstallationRepositoriesClient::Error, InstallationToken::Error => error
      Rails.logger.warn("GitHub setup failed: #{error.class} #{error.message}")
      redirect_to (setup_project ? settings_source_connect_project_path(setup_project) : projects_path),
                  alert: "GitHub App setup could not be completed, so nothing was connected. Try again in a minute."
    end

    private

    def setup_state
      return @setup_state if defined?(@setup_state)

      @setup_state = SetupState.verify(params[:state], user: current_user)
    end

    def setup_project
      return if setup_state&.project_uuid.blank?

      @setup_project ||= current_user.manageable_projects.find_by(uuid: setup_state.project_uuid)
    end

    # Back into the Connect GitHub task, at the step that picks repositories.
    def setup_redirect_path(project, installation)
      return projects_path unless project

      settings_source_connect_repositories_project_path(project, account: installation.uuid)
    end

    def link_installation_to_project(project, installation)
      project.project_github_installations.find_or_create_by!(github_installation: installation) do |link|
        link.linked_by = current_user
      end
    end

    def setup_notice(result, project)
      notice = "GitHub App connected. Synced #{result.repositories.size} repositories."
      return notice unless project

      "#{notice} Pick the ones #{project.name} runs."
    end
  end
end
