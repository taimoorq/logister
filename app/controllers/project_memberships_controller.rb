class ProjectMembershipsController < ApplicationController
  # Same wording whatever the reason, so the form does not confirm which email
  # addresses have accounts on this instance.
  SHARE_FAILED_MESSAGE = "We couldn't share this project with that email. Check the address and make sure the person has signed up and confirmed their Logister account, then try again.".freeze

  include ProjectScope
  include SetupWizardReturn
  include ProjectSettingsPages

  before_action :authenticate_user!
  before_action :set_managed_project
  before_action :set_membership, only: %i[update destroy]

  # The "Invite a person" task.
  def new
    @email = nil
    render_invite_task
  end

  def create
    user = User.find_by(email: membership_email.to_s.strip.downcase)

    if user.blank? || !user.confirmed?
      return refuse_invite(:not_shared, SHARE_FAILED_MESSAGE)
    end
    if user == @project.user
      return refuse_invite(:owner, user == current_user ? "You already own this project." : "#{user.email} already owns this project.")
    end

    membership = @project.project_memberships.new(user: user, role: membership_role)
    return refuse_invite(:already_member, membership.errors.full_messages.to_sentence) unless membership.save

    return redirect_to(setup_return_path, notice: "Project shared with #{user.email}.", status: :see_other) if setup_return_path

    flash_settings_banner("#{user.email} can now open #{@project.name} as #{membership.admin? ? 'an admin' : 'a member'}",
                          "New and reopened errors reach them by email. They change that in My notifications.")
    redirect_to settings_people_project_path(@project), status: :see_other
  end

  def update
    saved = @membership.update(role: membership_role)
    return redirect_to(setup_return_path, notice: "Member role updated.", status: :see_other) if setup_return_path

    row = helpers.dom_id(@membership)
    if saved
      render_settings_saved(row, saved_role_message, fallback_location: settings_people_project_path(@project))
    else
      render_settings_not_saved(row, "Not saved. Reload the page and choose the role again.",
                                fallback_location: settings_people_project_path(@project))
    end
  end

  def destroy
    summary = ProjectMemberRemovalSummary.new(membership: @membership)
    unassigned = helpers.assigned_issues_words(summary)
    @membership.destroy!

    if @membership.user == current_user
      redirect_to projects_path, status: :see_other, notice: "You no longer have access to #{@project.name}. An admin or its owner can invite you again."
    elsif setup_return_path
      redirect_to setup_return_path, notice: "Access removed.", status: :see_other
    else
      flash_settings_banner("#{@membership.user.email} no longer has access to #{@project.name}",
                            unassigned ? "#{unassigned.upcase_first} went back to unassigned." : "They had no issues assigned here. You can invite them again at any time.")
      redirect_to settings_people_project_path(@project), status: :see_other
    end
  end

  private

  def set_membership
    @membership = @project.project_memberships.find_by!(uuid: params[:uuid])
  end

  def membership_params
    params.require(:project_membership).permit(:email)
  end

  def membership_email
    membership_params[:email]
  end

  def membership_role
    ProjectMembership.normalize_role(params.require(:project_membership)[:role])
  end

  def saved_role_message
    self_changed = @membership.user == current_user
    if @membership.admin?
      "Saved. #{helpers.user_display_name(@membership.user)} can now manage keys and people"
    elsif self_changed
      "Saved. You are a member now, so you can’t manage this project any more"
    else
      "Saved. #{helpers.user_display_name(@membership.user)} can now view and triage, but not manage"
    end
  end

  # refusal picks the wording on the task's screen; message is the one sentence
  # the setup guide shows.
  def refuse_invite(refusal, message)
    return redirect_to(setup_return_path, alert: message, status: :see_other) if setup_return_path

    @refusal = refusal
    @email = membership_email
    @role = membership_role
    render_invite_task(status: :unprocessable_content)
  end

  def render_invite_task(status: :ok)
    @role ||= "viewer"
    @sign_up_available = RegistrationPolicy.current.sign_up_available?
    @task_frame = settings_task_frame(title: "Invite a person", page: :people)
    render :new, layout: "task", status: status
  end
end
