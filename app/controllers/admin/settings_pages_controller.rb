# frozen_string_literal: true

# The instance settings pages (all but Users, which has its own controller).
# Typed fields arrive together from the page's draft form: "Save changes" saves
# them, "Check" tries them out without saving.
class Admin::SettingsPagesController < Admin::SettingsController
  before_action :set_page

  def show
    @form = InstanceSettingsForm.new(page: @page, actor: current_user)
    InstanceConfiguration::TaskDraft.discard_expired!
  end

  def update
    @form = InstanceSettingsForm.new(page: @page, params: params, actor: current_user, request_id: request.request_id)
    return check if params[:operation] == "check"

    if @form.save
      flash_settings_banner(*saved_words) if @form.saved_keys.any?
      redirect_to instance_page_path(@page.key), status: :see_other
    else
      render :show, status: :unprocessable_content
    end
  end

  private

  def set_page
    @page = InstanceConfiguration::Pages.find!(params[:page])
  end

  def current_page_key
    @page.key
  end

  def saved_words
    titles = @form.saved_keys.map { |key| InstanceConfiguration::Wording.title(key) }
    title = titles.one? ? "#{titles.first} saved" : "#{titles.size} settings saved"
    detail = if @form.only_fallbacks?
      "Your deploy’s environment still decides. Logister uses what you saved if the variable is removed."
    elsif @form.restart_needed?
      "Restart the web and worker processes so all of them use it."
    else
      "It is in use now."
    end
    [ title, detail ]
  end

  # Tries the values on the page, typed or saved, and changes nothing.
  def check
    unless @form.valid?
      render :show, status: :unprocessable_content
      return
    end

    outcome = InstanceConfiguration::ServiceCheckRun.call(
      @page.check_section, actor: current_user, values: @form.changes, request_id: request.request_id
    )
    words = InstanceConfiguration::CheckWords.new(outcome)
    @check_details = outcome.details.except("candidate_rejected")

    if @form.changed?
      show_check_beside_draft(words, passed: outcome.passed?)
    elsif outcome.passed?
      flash_settings_banner(words.title, words.detail)
      redirect_to instance_page_path(@page.key), status: :see_other
    else
      @check_words = words
      render :show, status: :unprocessable_content
    end
  end

  # Writes the result into the page and leaves the typed values where they are.
  # A typed password could not be put back if the page were drawn again.
  def show_check_beside_draft(words, passed:)
    status = passed ? :ok : :unprocessable_content
    @check_words = words
    @check_passed = passed
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: turbo_stream.update("instance_check_result", partial: "admin/settings_pages/check_result",
                                                                         locals: { words: words, passed: passed, details: @check_details }), status: status
      end
      format.html { render :show, status: status }
    end
  end
end
