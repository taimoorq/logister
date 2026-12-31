# frozen_string_literal: true

module Github
  class InstallationsController < ApplicationController
    include ProjectScope
    include ProjectSettingsPages

    before_action :authenticate_user!
    before_action :set_managed_project
    before_action :set_installation

    def sync
      result = InstallationSync.resync(installation: @installation)

      flash_settings_banner("#{@installation.account_login} is synced",
                            "#{helpers.counted(result.repositories.size, 'repository')} #{result.repositories.one? ? 'is' : 'are'} visible to Logister.")
      redirect_to settings_source_project_path(@project), status: :see_other
    rescue InstallationSync::Error, InstallationRepositoriesClient::Error, InstallationToken::Error => error
      Rails.logger.warn("GitHub installation sync failed: #{error.class} #{error.message}")
      redirect_to settings_source_project_path(@project), status: :see_other,
                  alert: "GitHub didn’t answer, so #{@installation.account_login} was not synced. Nothing here changed. Try again in a minute."
    end

    private

    def set_installation
      @installation = @project.github_installations.find_by!(uuid: params[:uuid])
    end
  end
end
