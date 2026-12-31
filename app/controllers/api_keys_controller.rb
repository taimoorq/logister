class ApiKeysController < ApplicationController
  include ProjectScope
  include SetupWizardReturn
  include ProjectSettingsPages

  STEPS = [
    TaskFrame.step(:name, "Name it"),
    TaskFrame.step(:copy, "Copy it")
  ].freeze

  before_action :authenticate_user!
  before_action :set_managed_project

  # The "Create a key" task: name the key, then copy it. The key exists after
  # the first step, so the second has no way back.
  def new
    @api_key = @project.api_keys.new
    render_name_step
  end

  def create
    @api_key = @project.api_keys.new(api_key_params)
    @api_key.user = current_user

    if @api_key.save
      flash[:new_api_key_token] = @api_key.plain_token
      return redirect_to(setup_return_path, notice: "API key created. Copy it now; it will not be shown again.", status: :see_other) if setup_return_path

      flash[:new_api_key_name] = @api_key.name
      redirect_to settings_keys_copy_project_path(@project), status: :see_other
    elsif setup_return_path
      redirect_to setup_return_path, alert: @api_key.errors.full_messages.to_sentence, status: :see_other
    else
      render_name_step(status: :unprocessable_content)
    end
  end

  # Shows the token once: it is only in the flash of the request that made it.
  def copy
    @token = flash[:new_api_key_token].presence
    @name = flash[:new_api_key_name].presence
    unless @token
      return redirect_to settings_keys_project_path(@project), status: :see_other,
                         alert: "Logister shows a key once, right after it is created. If you didn’t copy yours, revoke it and create another."
    end

    response.headers["Cache-Control"] = "no-store"
    @task_frame = settings_task_frame(title: "Create a key", page: :keys, steps: STEPS, current: :copy)
    render :copy, layout: "task"
  end

  def revoked
    @api_keys = @project.api_keys.where.not(revoked_at: nil).order(revoked_at: :desc)
  end

  def destroy
    api_key = @project.api_keys.find_by!(uuid: params[:uuid] || params[:id])
    api_key.revoke!
    return redirect_to(setup_return_path, notice: "API key revoked.", status: :see_other) if setup_return_path

    others = @project.api_keys.active.count
    flash_settings_banner("#{api_key.name} is revoked",
                          others.zero? ? "#{@project.name} has no active key now, so it receives nothing until you create one." : "Anything still using it is refused. The other active #{'key'.pluralize(others)} #{others == 1 ? 'keeps' : 'keep'} working.")
    redirect_to settings_keys_project_path(@project), status: :see_other
  end

  private

  def render_name_step(status: :ok)
    @task_frame = settings_task_frame(title: "Create a key", page: :keys, steps: STEPS, current: :name)
    render :new, layout: "task", status: status
  end

  def api_key_params
    params.require(:api_key).permit(:name)
  end
end
