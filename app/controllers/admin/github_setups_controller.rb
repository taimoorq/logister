# frozen_string_literal: true

# "Set up the GitHub App" in two steps. GitHub is asked to accept the typed App
# ID and private key; everything is saved together once it does.
class Admin::GithubSetupsController < Admin::SettingsTaskController
  APP = %w[github.app_id github.app_slug].freeze
  KEYS = %w[github.private_key github.webhook_secret].freeze

  def show
    return finish if @step == :done
    return redirect_to(step_path(:app)) if @step == :keys && candidate("github.app_id").blank?

    render @step
  end

  def update
    @step == :app ? save_app : check_and_save
  end

  private

  def task_title = "Set up the GitHub App"

  def task_page = :github

  def task_path = admin_github_setup_path

  def steps
    [ TaskFrame.step(:app, "The App"), TaskFrame.step(:keys, "Keys", note: "Checks and saves") ]
  end

  def save_app
    @typed = typed_values(APP)
    if @typed.key?("github.app_id") && !@typed["github.app_id"].match?(/\A\d+\z/)
      @errors["github.app_id"] = "Type the App ID, which is a number."
    end
    if @typed.key?("github.app_slug") && !@typed["github.app_slug"].match?(/\A[a-z0-9-]+\z/i)
      @errors["github.app_slug"] = "Type only the last part of the App’s address, such as my-logister."
    end
    return render(:app, status: :unprocessable_content) if @errors.any?

    draft.store!(@typed)
    redirect_to step_path(:keys), status: :see_other
  end

  def check_and_save
    @typed = typed_values(KEYS)
    if @typed["github.private_key"].blank? && candidate("github.private_key").blank?
      @errors["github.private_key"] = "Paste the private key you generated in GitHub."
    elsif @typed["github.private_key"].present? && !@typed["github.private_key"].include?("PRIVATE KEY-----")
      @errors["github.private_key"] = "Paste the whole .pem file, including its first and last lines."
    end
    if @typed["github.webhook_secret"].blank? && candidate("github.webhook_secret").blank?
      @errors["github.webhook_secret"] = "Type the webhook secret you set in GitHub."
    end
    find_problems("github", KEYS) if @errors.empty?
    draft.store!(@typed.reject { |key, _| @errors.key?(key) })
    return render(:keys, status: :unprocessable_content) if @errors.any?

    outcome = run_check("github")
    unless outcome.passed?
      @check_words = InstanceConfiguration::CheckWords.new(outcome)
      return render(:keys, status: :unprocessable_content)
    end

    save_draft!
    redirect_to step_path(:done), status: :see_other
  end

  def finish
    return redirect_to(instance_page_path(:github)) unless instance_overview.page(:github).state == :working

    render :done
  end
end
