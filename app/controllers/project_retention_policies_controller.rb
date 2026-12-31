# How long a project keeps its data, and whether it is archived before it is
# removed: a one-step task for each period, which shows what it would remove
# before it is saved, and two switches that save at once.
class ProjectRetentionPoliciesController < ApplicationController
  include ProjectScope
  include ProjectSettingsPages

  SWITCHES = %w[archive_enabled archive_before_delete].freeze

  before_action :authenticate_user!
  before_action :set_managed_project
  before_action :load_policy

  def edit
    @kind = retention_kind!(params[:kind])
    @estimate = estimate_for(params.key?(:days) ? params[:days] : current_days)
    show_period_task
  end

  def update
    return save_period if params[:kind].present?
    return save_switch if switch_name

    if @retention_policy.update(retention_policy_params)
      flash_settings_banner("Storage & retention is saved", "The next nightly cleanup follows it.")
      redirect_to settings_data_project_path(@project), status: :see_other
    else
      redirect_to settings_data_project_path(@project), status: :see_other,
                  alert: "Nothing was saved. #{@retention_policy.errors.full_messages.to_sentence}."
    end
  end

  private

  def load_policy
    @retention_policy = ProjectRetentionPolicy.for(project: @project)
  end

  def retention_kind!(key)
    ProjectDataHelper.retention_kind(key) || raise(ActiveRecord::RecordNotFound, "No kind of data #{key.inspect}")
  end

  def current_days
    @retention_policy.public_send(@kind.attribute)
  end

  # Nil when the days are not a period this kind can have.
  def estimate_for(days)
    ProjectRetentionEstimate.new(project: @project, kind: @kind.kind, days: days, policy: @retention_policy)
  rescue ArgumentError
    nil
  end

  def save_period
    @kind = retention_kind!(params[:kind])
    @estimate = estimate_for(params.dig(:project_retention_policy, @kind.attribute))
    unless @estimate
      @period_error = "Pick one of the periods below, then save again."
      return show_period_task(status: :unprocessable_content)
    end

    # What a shorter period removes cannot be undone, so it is saved only once
    # the person has seen it: without JavaScript, or when they were quicker
    # than the number, the step comes back with it.
    if @estimate.shorter? && params[:cost_shown_for].to_s != @estimate.days.to_s
      @cost_unseen = true
      return show_period_task(status: :unprocessable_content)
    end

    if @retention_policy.update(@kind.attribute => @estimate.days)
      flash_settings_banner("#{@kind.title} are now kept #{helpers.retention_period_words(@estimate.days)}", saved_detail)
      redirect_to settings_data_project_path(@project), status: :see_other
    else
      @period_error = "#{@retention_policy.errors.full_messages.to_sentence}. Pick another period, then save again."
      show_period_task(status: :unprocessable_content)
    end
  end

  def saved_detail
    return "They stay until you choose a period. What was already removed doesn’t come back." if @estimate.days.nil?

    "The next nightly cleanup removes what is older#{', after archiving it' if @estimate.archived_first?}."
  end

  def show_period_task(status: :ok)
    @task_frame = settings_task_frame(title: "Change how long #{@kind.plural} are kept", page: :data)
    render :edit, layout: "task", status: status
  end

  # The switch that was flipped, when that is all the request changes.
  def switch_name
    keys = params.fetch(:project_retention_policy, {}).keys.map(&:to_s)
    keys.first if keys.one? && SWITCHES.include?(keys.first)
  end

  # The second switch needs the first, so turning the first off turns both off.
  def save_switch
    on = ActiveModel::Type::Boolean.new.cast(params.dig(:project_retention_policy, switch_name))
    guard_was_on = @retention_policy.archive_before_delete?
    changes = { switch_name => on }
    changes["archive_before_delete"] = false if switch_name == "archive_enabled" && !on

    unless @retention_policy.update(changes)
      return render_settings_not_saved(switch_name, "Not turned on. Turn on “Archive old data” first.", fallback_location: settings_data_project_path(@project))
    end

    message = switch_message(on, guard_was_on)
    respond_to do |format|
      format.turbo_stream { render turbo_stream: switch_streams(message) }
      format.html { redirect_to settings_data_project_path(@project), status: :see_other }
    end
  end

  def switch_message(on, guard_was_on)
    if switch_name == "archive_enabled"
      return "Saved" if on

      guard_was_on ? "Saved. Both are off, so old data is removed without a copy" : "Saved"
    else
      on ? "Saved. The next cleanup archives first" : "Saved. Old data is removed without a copy"
    end
  end

  # The switch keeps its place and its focus; everything on the page that says
  # what the two of them do together is drawn again.
  def switch_streams(message)
    overview = ProjectArchiveOverview.new(project: @project, policy: @retention_policy)
    locals = { overview: overview }
    streams = [
      turbo_stream.update("data_sentence", helpers.data_sentence(overview)),
      turbo_stream.update("data_health", helpers.data_health_pill(overview)),
      turbo_stream.update("data_notice", partial: "project_settings/data_notice", locals: locals)
    ]
    streams << turbo_stream.replace("archive_before_delete", partial: "project_settings/archive_guard_row", locals: locals) if switch_name == "archive_enabled"
    streams << helpers.settings_saved_stream(switch_name, message)
  end

  def retention_policy_params
    params.require(:project_retention_policy).permit(
      :hot_retention_days,
      :trace_retention_days,
      :error_retention_days,
      :archive_enabled,
      :archive_before_delete
    ).tap do |permitted|
      permitted[:error_retention_days] = nil if permitted.key?(:error_retention_days) && permitted[:error_retention_days].blank?
    end
  end
end
