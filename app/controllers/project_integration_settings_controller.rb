# The project's connection to App Store Connect, Google Play or Cloudflare
# Pages: the Connect task, the switch that turns imports on, importing now and
# disconnecting. The setup wizard posts to the same update and import, and gets
# its step back (see SetupWizardReturn).
class ProjectIntegrationSettingsController < ApplicationController
  include ProjectScope
  include SetupWizardReturn
  include ProjectSettingsPages

  before_action :authenticate_user!
  before_action :set_managed_project
  before_action :require_store_page, only: [ :edit, :destroy ]
  before_action :reject_archived_project

  def edit
    @store_connection = ProjectStoreConnection.new(project: @project)
    show_connect_task
  end

  def update
    @integration_setting = ProjectIntegrationSetting.for(project: @project, provider: requested_provider)
    connecting = @integration_setting.new_record?
    @integration_setting.assign_attributes(changed_attributes)
    saved = @integration_setting.save
    return answer_switch(saved) if switch_only?
    return render_not_saved unless saved
    return redirect_to(setup_return_path, notice: "#{@integration_setting.provider.humanize} settings updated.") if setup_return_path

    flash_settings_banner(*saved_words(connecting))
    redirect_to settings_page_path(:store), status: :see_other
  end

  def destroy
    setting = @project.integration_settings.find_by!(provider: ProjectStoreConnection.new(project: @project).provider)
    title = settings_navigation.page(:store).title
    setting.destroy!
    flash_settings_banner("#{title} is disconnected from #{@project.name}",
                          "The key on the server was not touched. You can connect it again whenever you like.")
    redirect_to settings_page_path(:store), status: :see_other
  end

  def import
    provider = params[:provider].to_s.presence_in(%w[google_play app_store_connect]) || "google_play"
    setting = @project.integration_settings.find_by!(provider: provider)
    label = provider == "app_store_connect" ? "App Store Connect" : "Google Play"

    unless setting.configured?
      redirect_to (setup_return_path || settings_store_project_path(@project)), alert: "Nothing was imported. Fill in the #{label} connection and turn imports on first."
      return
    end

    if provider == "app_store_connect"
      AppStoreConnectImportJob.perform_later(setting.id)
    else
      GooglePlayImportJob.perform_later(setting.id)
    end
    return redirect_to(setup_return_path, notice: "#{label} import queued.") if setup_return_path

    flash_settings_banner("The #{label} import has started", "It runs in the background. Reload this page in a minute to see the result.")
    redirect_to settings_page_path(:store), status: :see_other
  end

  private

  # Only the project types with a store have this page.
  def require_store_page
    require_settings_page!(:store)
  end

  def reject_archived_project
    return unless @project.archived?

    redirect_to settings_store_project_path(@project), status: :see_other,
                alert: "Distribution and platform imports are paused while this project is archived. Restore the project before changing or syncing an integration."
  end

  # The wizard's form names the provider; the settings pages leave it to the project.
  def requested_provider
    integration_setting_params[:provider].presence || ProjectSettingsNavigation::STORES.dig(@project.integration_kind, :provider).to_s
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

  # metadata also holds the last imported report, so the tracks are added to
  # it; assigning the form's metadata as it came would throw the report away.
  def changed_attributes
    attributes = integration_setting_params.to_h
    if attributes.key?("metadata")
      tracks = Array(attributes.dig("metadata", "track_allowlist")).compact_blank
      attributes["metadata"] = @integration_setting.metadata.merge("track_allowlist" => tracks)
    end
    attributes
  end

  def switch_only?
    integration_setting_params.keys == [ "enabled" ]
  end

  def answer_switch(saved)
    if saved
      render_settings_saved("store_enabled", @integration_setting.enabled? ? "Saved. Imports are on" : "Saved. Imports are off", fallback_location: settings_page_path(:store))
    else
      render_settings_not_saved("store_enabled", "Not turned on. Fill in the connection first, then try again.", fallback_location: settings_page_path(:store))
    end
  end

  def render_not_saved
    @google_play_integration_setting = @integration_setting if @integration_setting.provider_google_play?
    @app_store_connect_integration_setting = @integration_setting if @integration_setting.provider_app_store_connect?
    return if render_setup_return_with_errors(@integration_setting.errors.full_messages.to_sentence)

    require_settings_page!(:store)
    @store_connection = ProjectStoreConnection.new(project: @project, setting: @integration_setting)
    show_connect_task(status: :unprocessable_content)
  end

  def show_connect_task(status: :ok)
    title = @store_connection.title
    @task_frame = settings_task_frame(title: @store_connection.saved? ? "Change the connection" : "Connect #{title}", page: :store)
    render :edit, layout: "task", status: status
  end

  def saved_words(connecting)
    store = ProjectStoreConnection.new(project: @project, setting: @integration_setting)
    return [ "The #{store.title} details are saved", "Nothing is imported yet: the importer doesn’t run on this version." ] unless store.importer?
    return [ "The #{store.title} connection is saved", "Importing is off. Turn it on when the connection is complete." ] unless @integration_setting.enabled?

    [ connecting ? "#{store.title} is connected" : "The #{store.title} connection is saved",
      "The next import runs within 15 minutes, or start one now." ]
  end
end
