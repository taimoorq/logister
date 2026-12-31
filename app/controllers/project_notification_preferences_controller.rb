class ProjectNotificationPreferencesController < ApplicationController
  include ProjectScope
  include SetupWizardReturn
  include ProjectSettingsPages

  # RFC 8058 one-click unsubscribe: mail providers POST without a CSRF token.
  # The signed token in the URL is the credential, and GET only confirms.
  skip_before_action :verify_authenticity_token, only: :unsubscribe
  before_action :authenticate_user!, only: [ :edit, :update ]
  before_action :set_accessible_project, only: [ :edit, :update ]
  before_action :set_unsubscribe_preference, only: [ :confirm_unsubscribe, :unsubscribe ]

  # The typed fields behind one row of My notifications.
  def edit
    @notification_preference = ProjectNotificationPreference.for(user: current_user, project: @project)
    show_rule(notification_rule!(params[:rule]))
  end

  def update
    @notification_preference = ProjectNotificationPreference.for(user: current_user, project: @project)
    rule = notification_rule!(params[:rule]) if params[:rule].present?
    saved = @notification_preference.update(rule ? rule_params(rule) : notification_preference_params)
    return answer_row(saved) if !rule && row_attribute

    if saved
      return redirect_to(setup_return_path, notice: "Email notification settings updated.") if setup_return_path

      flash_settings_banner(*(rule ? rule_saved_words(rule) : [ "My notifications are saved" ]))
      redirect_to settings_notifications_project_path(@project), status: :see_other
    else
      return if render_setup_return_with_errors(@notification_preference.errors.full_messages.to_sentence)
      return show_rule(rule, status: :unprocessable_content) if rule

      redirect_to settings_notifications_project_path(@project), status: :see_other,
                  alert: "Nothing was saved. #{@notification_preference.errors.full_messages.to_sentence}."
    end
  end

  def confirm_unsubscribe
    render :confirm_unsubscribe, layout: "auth"
  end

  def unsubscribe
    @preference.unsubscribe_from_project_email!

    respond_to do |format|
      format.html { render :unsubscribed, layout: "auth" }
      format.any { head :ok }
    end
  end

  private

  def notification_rule!(key)
    ProjectNotificationsHelper.rule(key) || raise(ActiveRecord::RecordNotFound, "No notification rule #{key.inspect}")
  end

  def show_rule(rule, status: :ok)
    @rule = rule
    @known_environments = ProjectConnectionEnvironments.new(@project).groups.flat_map(&:last) if rule.key == "matches"
    render :edit, status: status
  end

  # Only what the page shows, so a rule cannot change another one.
  def rule_params(rule)
    fields = rule.fields
    fields += rule.mobile_only_fields if helpers.mobile_project?(@project)
    params.require(:project_notification_preference).permit(*fields)
  end

  def rule_saved_words(rule)
    words = helpers.notification_rule_words(rule.key, @notification_preference)
    switch = { "noisy-error" => :frequent_error_enabled, "error-spike" => :project_spike_enabled,
               "slow-requests" => :performance_alerts_enabled, "quiet-hours" => :quiet_hours_enabled }[rule.key]
    off = "#{rule.title} is off, so this counts once you turn it on." if switch && !@notification_preference.public_send(switch)
    [ "#{rule.title} is saved", [ "#{words}.", off ].compact.join(" ") ]
  end

  # The switch or list choice that was changed, when that is all there is.
  def row_attribute
    keys = params.fetch(:project_notification_preference, {}).keys.map(&:to_s)
    keys.first if keys.one? && params[:setup_return].blank? && ProjectNotificationsHelper::SAVE_AT_ONCE.key?(keys.first)
  end

  # "Saved" in the row, and the sentence at the top says it too.
  def answer_row(saved)
    row = ProjectNotificationsHelper::SAVE_AT_ONCE.fetch(row_attribute)
    location = settings_notifications_project_path(@project)
    unless saved
      return render_settings_not_saved(row, "Not saved. #{@notification_preference.errors.full_messages.to_sentence}.", fallback_location: location)
    end

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          turbo_stream.update("notification_sentence", helpers.notification_sentence(@notification_preference)),
          helpers.settings_saved_stream(row)
        ]
      end
      format.html { redirect_to location, status: :see_other }
    end
  end

  def set_unsubscribe_preference
    @preference = ProjectNotificationPreference.find_by_unsubscribe_token(params[:token])
    return if @preference

    respond_to do |format|
      format.html { render :invalid_unsubscribe, layout: "auth", status: :not_found }
      format.any { head :not_found }
    end
  end

  def notification_preference_params
    params.require(:project_notification_preference).permit(
      :first_occurrence_enabled,
      :regression_enabled,
      :frequent_error_enabled,
      :frequent_error_threshold_count,
      :frequent_error_window_minutes,
      :milestone_alerts_enabled,
      :workflow_mode,
      :monitor_alerts_enabled,
      :project_spike_enabled,
      :project_spike_threshold_count,
      :project_spike_window_minutes,
      :performance_alerts_enabled,
      :performance_p95_threshold_ms,
      :mobile_health_notifications_enabled,
      :release_notifications_enabled,
      :usage_notifications_enabled,
      :retention_notifications_enabled,
      :environment_filter,
      :severity_filter,
      :status_filter,
      :mobile_source_filter,
      :mobile_diagnostic_kind_filter,
      :mobile_build_filter,
      :mobile_channel_filter,
      :mobile_artifact_state_filter,
      :late_arrival_policy,
      :immediate_email_limit_per_hour,
      :quiet_hours_enabled,
      :quiet_hours_start,
      :quiet_hours_end,
      :digest_frequency,
      :digest_send_hour,
      :time_zone
    )
  end
end
