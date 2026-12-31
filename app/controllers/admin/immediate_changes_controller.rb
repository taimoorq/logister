# frozen_string_literal: true

# A switch or a list choice on an instance settings page, saved as it changes.
class Admin::ImmediateChangesController < Admin::SettingsController
  def update
    page = InstanceConfiguration::Pages.find!(params[:page])
    raise ActiveRecord::RecordNotFound unless page.setting_keys.include?(params[:key])

    result = InstanceConfiguration::ImmediateChange.call(
      page: page, key: params[:key], value: params[:value], actor: current_user, request_id: request.request_id
    )
    row_id = helpers.instance_row_id(params[:key])

    if result.saved?
      render_settings_saved(row_id, result.message, fallback_location: instance_page_path(page.key))
    else
      render_settings_not_saved(row_id, result.message, fallback_location: instance_page_path(page.key))
    end
  end
end
