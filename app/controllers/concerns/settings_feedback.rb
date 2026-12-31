# frozen_string_literal: true

# How a settings action answers: "Saved" in the row for a switch or a list
# choice, and one banner on the page that a finished one-step task returns to.
module SettingsFeedback
  extend ActiveSupport::Concern

  private

  # Confirms the change in its row. Without Turbo the browser goes back to the
  # page, which shows the saved value.
  def render_settings_saved(row_id, message = "Saved", fallback_location:)
    respond_to do |format|
      format.turbo_stream { render turbo_stream: helpers.settings_saved_stream(row_id, message) }
      format.html { redirect_to fallback_location, status: :see_other }
    end
  end

  # Refuses the change in its row; the control goes back to what is saved. The
  # message says what was not saved and what to do next.
  def render_settings_not_saved(row_id, message, fallback_location:)
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: helpers.settings_not_saved_stream(row_id, message), status: :unprocessable_content
      end
      format.html { redirect_to fallback_location, alert: message, status: :see_other }
    end
  end

  # What changed, then what happens next. The settings frame shows it once, on
  # the next page.
  def flash_settings_banner(title, detail = nil)
    flash[:settings_banner] = { "title" => title, "detail" => detail }.compact
  end
end
