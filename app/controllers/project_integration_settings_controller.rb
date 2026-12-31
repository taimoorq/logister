class ProjectIntegrationSettingsController < ApplicationController
  include ProjectScope
  include SetupWizardReturn
  include ProjectSettingsPages

  before_action :authenticate_user!
  before_action :set_managed_project
  before_action :reject_archived_project

  def update
    @integration_setting = ProjectIntegrationSetting.for(
      project: @project,
      provider: integration_setting_params.fetch(:provider)
    )
    @integration_setting.assign_attributes(integration_setting_params)

    if @integration_setting.save
      redirect_to (setup_return_path || settings_store_project_path(@project)),
                  notice: "#{@integration_setting.provider.humanize} settings updated."
    else
      @cloudflare_integration_setting = @integration_setting if @integration_setting.provider_cloudflare_pages?
      @google_play_integration_setting = @integration_setting if @integration_setting.provider_google_play?
      @app_store_connect_integration_setting = @integration_setting if @integration_setting.provider_app_store_connect?
      return if render_setup_return_with_errors(@integration_setting.errors.full_messages.to_sentence)

      render_settings_page(:store, status: :unprocessable_content)
    end
  end

  def import
    provider = params[:provider].to_s.presence_in(%w[google_play app_store_connect]) || "google_play"
    setting = @project.integration_settings.find_by!(provider: provider)
    label = provider == "app_store_connect" ? "App Store Connect" : "Google Play"

    unless setting.configured?
      redirect_to (setup_return_path || settings_store_project_path(@project)), alert: "Configure #{label} credentials before importing."
      return
    end

    if provider == "app_store_connect"
      AppStoreConnectImportJob.perform_later(setting.id)
    else
      GooglePlayImportJob.perform_later(setting.id)
    end
    redirect_to (setup_return_path || settings_store_project_path(@project)), notice: "#{label} import queued."
  end

  private

  def reject_archived_project
    return unless @project.archived?

    redirect_to settings_store_project_path(@project),
                alert: "Distribution and platform imports are paused while this project is archived. Restore the project before changing or syncing an integration."
  end

  def integration_setting_params
    params.require(:project_integration_setting).permit(
      :provider,
      :enabled,
      :account_id,
      :external_project_id,
      :external_project_name,
      :credential_reference,
      metadata: { track_allowlist: [] }
    ).tap do |permitted|
      permitted[:enabled] = ActiveModel::Type::Boolean.new.cast(permitted[:enabled]) if permitted.key?(:enabled)
    end
  end
end
