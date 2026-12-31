# frozen_string_literal: true

# What the instance settings tasks share. A task takes several screens, so what
# is typed waits in a TaskDraft on the server until the last step has checked it
# and saves everything at once. Secrets go from the browser to the draft and
# never back.
class Admin::SettingsTaskController < Admin::SettingsController
  layout "task"

  before_action :set_step, only: %i[show update]

  helper_method :field_value, :field_error, :draft

  # Opens the task afresh. Steps are reached through their own addresses.
  def start
    draft.discard!
    redirect_to step_path(steps.first.key)
  end

  private

  # --- What each task says about itself ------------------------------------

  def task_title = raise(NotImplementedError)

  # The page of instance settings the task belongs to and returns to.
  def task_page = raise(NotImplementedError)

  def steps = raise(NotImplementedError)

  # Path of the task's own address, without a step.
  def task_path = raise(NotImplementedError)

  # --- Steps ---------------------------------------------------------------

  # Addresses use hyphens where keys use underscores: sign-in.
  def step_path(key)
    "#{task_path}/#{key.to_s.dasherize}"
  end

  def set_step
    @step = [ *steps.map(&:key), :done ].find { |key| key.to_s.dasherize == params[:step] }
    @errors = {}
    @task_frame = task_frame(@step == :done ? TaskFrame::FINISHED : @step)
  end

  def task_frame(current)
    page = InstanceConfiguration::Pages.find!(task_page)
    TaskFrame.new(
      title: task_title,
      exit_to: page.title,
      exit_path: instance_page_path(page.key),
      crumbs: [ [ Admin::SettingsController::AREA, admin_root_path ], [ page.title, instance_page_path(page.key) ] ],
      steps: steps,
      current: current
    )
  end

  # --- Values --------------------------------------------------------------

  def draft
    @draft ||= InstanceConfiguration::TaskDraft.new(task: task_page, user: current_user)
  end

  # What was submitted for these settings. One that the environment controls has
  # no field, so it is never taken from the request.
  def typed_values(keys)
    raw = params[:settings].respond_to?(:permit) ? params[:settings].permit(*keys).to_h : {}
    raw.slice(*keys).reject { |key, _| InstanceConfiguration.entry(key).environment_override? }.transform_values { |value| value.to_s.strip }
  end

  # The value a setting would have if the draft were saved now.
  def candidate(key)
    InstanceConfiguration.entry(key, overrides: draft.values.slice(key)).effective_value
  end

  # What a field shows: what was just typed, else the draft, else what is saved.
  def field_value(key)
    entry = InstanceConfiguration.entry(key)
    return "" if entry.secret?

    @typed.to_h.fetch(key) { draft.values.fetch(key) { InstanceSettingsForm.shown_value(entry) } }
  end

  def field_error(key)
    @errors[key]
  end

  # Whole-number rules, then what the candidate check refuses among these keys.
  def find_problems(section, keys)
    keys.each do |key|
      next unless InstanceConfiguration::Registry.definition!(key).type == :integer

      problem = InstanceConfiguration::ProblemWords.number_problem(key, @typed[key])
      @errors[key] = problem if problem
    end
    return if @errors.any?

    problems = InstanceConfiguration::CandidateCheck.call(section, values: draft.values.merge(@typed.compact_blank)).problems
    @errors.merge!(InstanceConfiguration::ProblemWords.by_setting(problems).slice(*keys))
  end

  def run_check(section)
    InstanceConfiguration::ServiceCheckRun.call(section, actor: current_user, values: draft.values, request_id: request.request_id)
  end

  # Saves the draft on the task's page and forgets it.
  def save_draft!
    InstanceConfiguration.save_page!(task_page, values: draft.values, actor: current_user, request_id: request.request_id)
    InstanceConfiguration::Runtime.apply!
    draft.discard!
  end
end
