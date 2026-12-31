# frozen_string_literal: true

# What a newly claimed Logister has to pass before it is used: its address and
# its background jobs. Each step checks what is typed, then saves it. Until both
# passed, ApplicationController brings administrators back here.
class Admin::FirstRunSetupsController < Admin::SettingsTaskController
  STEP_PAGES = { address: :instance, jobs: :jobs }.freeze
  STEP_SETTINGS = { address: %w[general.public_url], jobs: %w[background_jobs.redis_url] }.freeze

  before_action :leave_when_complete, except: :start

  def start
    flash.keep
    return redirect_to(admin_root_path) if installation.complete?

    redirect_to step_path(passed?(:address) ? :jobs : :address)
  end

  def show
    return redirect_to(step_path(:address)) if @step == :jobs && !passed?(:address)

    render @step
  end

  def update
    keys = STEP_SETTINGS.fetch(@step)
    section = InstanceConfiguration::Pages.find!(task_page).check_section
    @typed = typed_values(keys)
    find_problems(section, keys)
    return render(@step, status: :unprocessable_content) if @errors.any?

    draft.store!(@typed)
    outcome = run_check(section)
    unless outcome.passed?
      @check_words = InstanceConfiguration::CheckWords.new(outcome)
      return render(@step, status: :unprocessable_content)
    end

    save_draft!
    installation.complete! if installation.required_steps_verified?
    redirect_to step_path(installation.complete? ? :done : STEP_PAGES.keys.find { |step| !passed?(step) }), status: :see_other
  end

  private

  def task_title = "Set up this Logister"

  def task_page = STEP_PAGES.fetch(@step, :instance)

  def task_path = admin_first_run_setup_path

  def steps
    [ TaskFrame.step(:address, "Its address"), TaskFrame.step(:jobs, "Background jobs") ]
  end

  def task_frame(current)
    TaskFrame.new(title: task_title, exit_to: AREA, exit_path: admin_root_path, crumbs: [ [ AREA, admin_root_path ] ], steps: steps, current: current)
  end

  def installation
    @installation ||= Installation.current
  end

  # The step's check passed on the settings as they are now.
  def passed?(step)
    section = InstanceConfiguration::Pages.find!(STEP_PAGES.fetch(step)).check_section
    row = installation.installation_steps.find_by(key: section)
    row.present? && row.verified? && row.configuration_fingerprint == InstanceConfiguration.fingerprint(section)
  end

  # Once setup is finished only its last screen is left to see.
  def leave_when_complete
    if installation.complete?
      redirect_to admin_root_path unless @step == :done
    elsif @step == :done
      redirect_to admin_first_run_setup_path
    end
  end
end
