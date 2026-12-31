# frozen_string_literal: true

# The Change password task. Devise checks the current password and the rules for
# the new one. The new password ends every other browser's session; this one is
# signed in again, and command line sessions carry their own tokens.
class Users::AccountPasswordsController < ApplicationController
  include SettingsFeedback

  layout "task"

  before_action :authenticate_user!
  before_action :set_task_frame

  def show
    @user = current_user
  end

  def update
    @user = User.find(current_user.id)

    if change_password(params.expect(user: %i[current_password password password_confirmation]).to_h)
      bypass_sign_in(@user)
      flash_settings_banner("Your password is changed", helpers.password_changed_detail(AccountCliSessions.new(@user).active_count))
      redirect_to account_path, status: :see_other
    else
      render :show, status: :unprocessable_content
    end
  end

  private

  def change_password(passwords)
    # Devise skips the match check when no confirmation is sent at all.
    passwords[:password_confirmation] = passwords[:password_confirmation].to_s
    return @user.update_with_password(passwords) if passwords[:password].present?

    # To Devise a blank new password means "keep the current one", which would
    # look like a change that worked.
    refuse_blank_password(passwords[:current_password])
  end

  def refuse_blank_password(current_password)
    unless @user.valid_password?(current_password)
      @user.errors.add(:current_password, current_password.blank? ? :blank : :invalid)
    end
    @user.errors.add(:password, :blank)
    false
  end

  def set_task_frame
    @task_frame = TaskFrame.new(
      title: "Change password",
      exit_to: "My account",
      exit_path: account_path,
      crumbs: [ [ "My account", account_path ] ]
    )
  end
end
