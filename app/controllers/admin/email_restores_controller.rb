# frozen_string_literal: true

# "Put previous settings back": undoes the last save of the email settings.
class Admin::EmailRestoresController < Admin::SettingsController
  def create
    result = InstanceConfiguration::PreviousEmailSettings.restore!(actor: current_user, request_id: request.request_id)
    if result.restored?
      flash_settings_banner("The previous email settings are back in use",
                            "The ones you replaced them with are gone. Restart the web and worker processes, then send a test email to be sure.")
      redirect_to instance_page_path(:email), status: :see_other
    else
      redirect_to instance_page_path(:email), alert: result.message, status: :see_other
    end
  end
end
