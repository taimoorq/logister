# frozen_string_literal: true

# Moving dashboards to ClickHouse in five steps, and going back. Each step does
# one thing and saves it, so the move can be left and continued later: the page
# and this task both read how far it has come from what was saved and checked.
class Admin::AnalyticsMovesController < Admin::SettingsTaskController
  CONNECTION = %w[clickhouse.url clickhouse.database clickhouse.username clickhouse.password].freeze
  MODE = "clickhouse.mode"
  STEP_KEYS = { connect: :connect, prepare: :prepare, copy: :copy_new, history: :copy_history, switch: :switch }.freeze

  helper_method :move, :mode_entry, :check_facts

  # Continues where the move stands.
  def start
    draft.discard!
    current = move.current_step
    return redirect_to(instance_page_path(:analytics)) if current.nil? || move.finished?

    redirect_to step_path(STEP_KEYS.key(current.key))
  end

  def show
    return finish if @step == :done
    return redirect_to(instance_page_path(:analytics)) if move.finished?
    return redirect_to(admin_analytics_move_path) unless reached?(@step)

    render @step
  end

  def update
    return read_from_postgresql if @step == :switch && params[:direction] == "back"
    return redirect_to(admin_analytics_move_path, status: :see_other) if move.finished? || !reached?(@step)

    send("save_#{@step}")
  end

  # "Stop using ClickHouse"
  def destroy
    change_mode("disabled") do
      flash_settings_banner("ClickHouse is no longer used",
                            "New events go to PostgreSQL only. Restart the web and worker processes so all of them stop using ClickHouse.")
    end
  end

  private

  def task_title = "Move dashboards to ClickHouse"

  def task_page = :analytics

  def task_path = admin_analytics_move_path

  def steps
    [
      TaskFrame.step(:connect, "Connect"),
      TaskFrame.step(:prepare, "Prepare tables"),
      TaskFrame.step(:copy, "Copy new events", note: "Needs a restart"),
      TaskFrame.step(:history, "Check history"),
      TaskFrame.step(:switch, "Switch", note: "Needs a restart")
    ]
  end

  def move
    @move ||= InstanceConfiguration::AnalyticsMove.new
  end

  def mode_entry
    @mode_entry ||= InstanceConfiguration.entry(MODE)
  end

  # What the latest check of these settings found.
  def check_facts
    @check_facts ||= InstanceConfiguration::ServiceChecks.latest("clickhouse").then { |check| check&.current? ? check.facts : {} }
  end

  # Every step up to the first one that isn't done yet.
  def reached?(step)
    current = move.current_step or return true
    move.steps.index { |candidate| candidate.key == STEP_KEYS.fetch(step) } <= move.steps.index(current)
  end

  # --- The steps -----------------------------------------------------------

  def save_connect
    @typed = typed_values(CONNECTION)
    @errors["clickhouse.url"] = "Type the address of your ClickHouse, starting with https://." if @typed.key?("clickhouse.url") && @typed["clickhouse.url"].blank?
    find_problems("clickhouse", CONNECTION) if @errors.empty?
    draft.store!(@typed.reject { |key, _| @errors.key?(key) })
    return render(:connect, status: :unprocessable_content) if @errors.any?

    outcome = run_check("clickhouse")
    unless outcome.details["healthy"] == true
      @check_words = InstanceConfiguration::CheckWords.new(outcome)
      return render(:connect, status: :unprocessable_content)
    end

    save_draft!
    redirect_to step_path(:prepare), status: :see_other
  end

  def save_prepare
    prepared = InstanceConfiguration::AnalyticsTables.prepare!(actor: current_user, request_id: request.request_id)
    if prepared && run_check("clickhouse").details["ready"] == true
      redirect_to step_path(:copy), status: :see_other
    else
      @failed = true
      render :prepare, status: :unprocessable_content
    end
  end

  def save_copy
    return redirect_to(step_path(:history), status: :see_other) if move.started?
    return render(:copy, status: :unprocessable_content) if mode_entry.environment_override?

    save_mode!("dual_write")
    redirect_to step_path(:history), status: :see_other
  end

  def save_history
    outcome = run_check("clickhouse")
    @checked = true
    @move = @check_facts = nil
    return redirect_to(step_path(:switch), status: :see_other) if outcome.passed?

    @check_words = InstanceConfiguration::CheckWords.new(outcome)
    render :history, status: :unprocessable_content
  end

  def save_switch
    return render(:switch, status: :unprocessable_content) if mode_entry.environment_override?
    unless InstanceConfiguration::ServiceChecks.ready_for_reads?
      return redirect_to(step_path(:history), status: :see_other)
    end

    save_mode!("read_preferred")
    redirect_to step_path(:done), status: :see_other
  end

  def finish
    return redirect_to(admin_analytics_move_path) unless move.finished?

    render :done
  end

  # --- Going back ----------------------------------------------------------

  def read_from_postgresql
    change_mode("dual_write") do
      flash_settings_banner("Dashboards go back to PostgreSQL",
                            "ClickHouse still gets a copy of every new event. Restart the web and worker processes so every page reads from PostgreSQL.")
    end
  end

  def change_mode(mode)
    if mode_entry.environment_override?
      return redirect_to(instance_page_path(:analytics), status: :see_other,
                         alert: "Nothing changed. Your deploy’s environment sets this with #{mode_entry.active_environment_key}. Set it to #{mode} there and restart.")
    end

    if mode_entry.effective_value != mode && !(mode == "dual_write" && !move.started?)
      save_mode!(mode)
      yield
    end
    redirect_to instance_page_path(:analytics), status: :see_other
  end

  def save_mode!(mode)
    InstanceConfiguration.save_page!(:analytics, values: { MODE => mode }, actor: current_user, request_id: request.request_id)
    InstanceConfiguration::Runtime.apply!
  end
end
