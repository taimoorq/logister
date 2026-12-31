# frozen_string_literal: true

# Signs command line sessions out from My account. Only the signed-in person's
# own sessions can be found here. The list is redrawn in place, so a name or
# email being typed on the same page is neither lost nor asked about.
class Users::CliAccessTokensController < ApplicationController
  include SettingsFeedback

  SIGN_IN_AGAIN = "must run logister auth login before it can use Logister again."

  before_action :authenticate_user!

  def destroy
    cli_session = current_user.cli_access_tokens.find_by!(uuid: params[:uuid])
    name = cli_session.name.truncate(80)

    if cli_session.active?
      cli_session.revoke!
      render_signed_out("#{name} is signed out", "That terminal #{SIGN_IN_AGAIN} #{others_still_signed_in}")
    else
      render_signed_out("#{name} had already ended", "Nothing changed. That terminal #{SIGN_IN_AGAIN}")
    end
  end

  def destroy_all
    now = Time.current
    count = current_user.cli_access_tokens.active.update_all(revoked_at: now, updated_at: now)

    if count.zero?
      render_signed_out("No command line session was signed in", "Nothing changed.")
    else
      render_signed_out(
        "#{helpers.pluralize(count, 'command line session')} #{count == 1 ? 'is' : 'are'} signed out",
        "Each terminal #{SIGN_IN_AGAIN} You are still signed in here."
      )
    end
  end

  private

  def render_signed_out(title, detail)
    respond_to do |format|
      format.turbo_stream do
        cli_sessions = AccountCliSessions.new(current_user)
        render turbo_stream: [
          turbo_stream.update("account-lead", helpers.account_lead(current_user, cli_sessions.active_count)),
          turbo_stream.replace("account-cli-sessions", partial: "users/accounts/cli_sessions",
                                                       locals: { cli_sessions:, banner: [ title, detail ] })
        ]
      end
      format.html do
        flash_settings_banner(title, detail)
        redirect_to account_path, status: :see_other
      end
    end
  end

  def others_still_signed_in
    others = current_user.cli_access_tokens.active.count
    return "No other command line session is signed in." if others.zero?

    "#{helpers.pluralize(others, 'other command line session')} #{others == 1 ? 'is' : 'are'} still signed in."
  end
end
