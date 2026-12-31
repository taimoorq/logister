# frozen_string_literal: true

# Everyone with an account, and what an administrator can do for one person:
# confirm them, send the confirmation email again, or delete the account.
class Admin::UsersController < Admin::SettingsController
  include TableCursorPagination

  # Looking after people does not claim the installation, as it never did.
  skip_before_action :claim_installation
  before_action :set_user, only: %i[show confirm resend_confirmation destroy]

  def index
    @query = params[:q].to_s.strip
    @waiting_only = params[:waiting].present?
    @people_count = User.count
    @waiting_count = User.where(confirmed_at: nil).count

    people = User.all
    people = people.where(confirmed_at: nil) if @waiting_only
    if @query.present?
      like = "%#{ActiveRecord::Base.sanitize_sql_like(@query.downcase)}%"
      people = people.where("LOWER(email) LIKE ? OR LOWER(COALESCE(name, '')) LIKE ?", like, like)
    end

    @users_page = cursor_page(people, before: params[:before], after: params[:after], timestamp_column: :created_at)
    @users = @users_page.records
    @projects_count = Project.where(user_id: @users.map(&:id)).group(:user_id).count
  end

  def show
    @summary = UserDeletionSummary.new(user: @user, acting_user: current_user)
    @api_keys = @user.api_keys.includes(:project).order(created_at: :desc).limit(20)
  end

  def confirm
    return if already_confirmed

    if @user.confirm
      flash_settings_banner("#{helpers.person_first_name(@user)} can sign in now",
                            "Logister sent no email about it, so let them know yourself.")
      redirect_to admin_user_path(@user), status: :see_other
    else
      redirect_to admin_user_path(@user), status: :see_other,
                  alert: "The account wasn’t confirmed: #{@user.errors.full_messages.to_sentence}."
    end
  end

  def resend_confirmation
    return if already_confirmed

    @user.send_confirmation_instructions
    flash_settings_banner("The confirmation email is on its way to #{@user.email}",
                          "A worker sends it in the next few moments. #{helpers.person_first_name(@user)} can sign in after opening its link.")
    redirect_to admin_user_path(@user), status: :see_other
  end

  # Projects the person owns go first, in the background. The account itself is
  # deleted on a second visit, once they are gone.
  def destroy
    summary = UserDeletionSummary.new(user: @user, acting_user: current_user)
    return refuse_deletion(helpers.deletion_blocked_words(summary).join(" ")) if summary.blocked_reason

    # The phrase the page asked for, sent back as it was. When the person's
    # projects changed since then, it no longer fits and nothing is deleted.
    unless summary.confirmed_by?(params[:confirmed])
      return refuse_deletion("#{helpers.person_first_name(@user)} owns #{helpers.pluralize(summary.owned_projects_count, 'project')}. Check what would be deleted, then confirm again.")
    end

    summary.deletes_projects_first? ? delete_projects(summary) : delete_account
  rescue ActiveRecord::InvalidForeignKey
    refuse_deletion("Other records still name #{helpers.person_first_name(@user)}, so the account has to stay.")
  end

  private

  def current_page_key
    :users
  end

  def set_user
    @user = User.find_by!(uuid: params[:uuid])
  end

  def already_confirmed
    return false unless @user.confirmed?

    flash_settings_banner("#{helpers.person_first_name(@user)}’s email address was already confirmed", "Nothing changed.")
    redirect_to admin_user_path(@user), status: :see_other
    true
  end

  def delete_projects(summary)
    projects = summary.owned_projects.map(&:project)
    # One that is already being deleted goes on undisturbed.
    under_way = ProjectPurge.active.where(source_project_id: projects.map(&:id)).where.not(status: ProjectPurge::STOPPED_STATUSES).pluck(:source_project_id)
    projects.reject { |project| project.id.in?(under_way) }.each do |project|
      Logister::ProjectPurgeRequest.new(project: project, requested_by: current_user).call
    end

    flash_settings_banner("#{projects.map(&:name).to_sentence} #{projects.one? ? 'is' : 'are'} being deleted",
                          "#{projects.one? ? 'It is' : 'They are'} switched off already, and the data goes in the background. " \
                          "Come back here to delete the account when #{projects.one? ? 'it is' : 'they are'} gone.")
    redirect_to admin_user_path(@user), status: :see_other
  end

  def delete_account
    email = @user.email
    @user.destroy!
    flash_settings_banner("The account #{email} was deleted", "Someone with that address can only come back by signing up again.")
    redirect_to admin_users_path, status: :see_other
  end

  def refuse_deletion(reason)
    redirect_to admin_user_path(@user), status: :see_other, alert: "Nothing was deleted. #{reason}"
  end
end
