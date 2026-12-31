# frozen_string_literal: true

# My account: the signed-in person's name, email, sign-in and command line
# sessions on one page. Name and email save together. An email change keeps
# Devise's rules: it needs the current password, and the new address takes over
# only once the link sent to it has been opened.
class Users::AccountsController < ApplicationController
  include SettingsFeedback

  before_action :authenticate_user!
  before_action :load_cli_sessions

  def show
    @user = current_user
  end

  def update
    # A copy, so a refused name or email never shows in the navigation.
    @user = User.find(current_user.id)
    profile = params.expect(user: %i[name email current_password]).to_h
    email_change = email_change?(profile[:email])

    if save_profile(profile, email_change)
      flash_profile_saved(email_change)
      redirect_to account_path, status: :see_other
    else
      @refused = true
      render :show, status: :unprocessable_content
    end
  end

  private

  def load_cli_sessions
    @cli_sessions = AccountCliSessions.new(current_user)
  end

  def email_change?(email)
    !email.nil? && email.strip.downcase != current_user.email
  end

  def save_profile(profile, email_change)
    return @user.update_with_password(profile) if email_change

    @user.update(profile.slice(:name))
  end

  def flash_profile_saved(email_change)
    name_saved = @user.saved_change_to_name?

    if email_change
      detail = "Open it to finish changing your email. Until then you sign in as #{current_user.email}."
      detail += " Your name is saved." if name_saved
      flash_settings_banner("We sent a link to #{@user.unconfirmed_email}", detail)
    elsif name_saved
      flash_settings_banner("Your name is saved", "Logister shows you as #{helpers.user_display_name(@user)} from now on.")
    else
      flash_settings_banner("Your profile is saved", "It already matched what you sent, so nothing changed.")
    end
  end
end
