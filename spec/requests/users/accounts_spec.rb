# frozen_string_literal: true

require "rails_helper"
require "nokogiri"

RSpec.describe "My account", type: :request do
  let(:password) { "correct-horse-battery" }
  let(:user) { create(:user, name: "Dana Kim", email: "dana@example.com", password: password, password_confirmation: password) }

  before { sign_in user }

  def document
    Nokogiri::HTML.parse(response.body)
  end

  def group(id)
    document.at_css("##{id}")
  end

  def banner
    document.at_css(".st-banner-success").text.squish
  end

  describe "GET /account" do
    it "opens by saying how the account stands and shows each part" do
      create_list(:cli_access_token, 2, user: user)

      get account_path

      expect(response).to have_http_status(:ok)
      expect(document.at_css("h1").text).to eq("My account")
      expect(document.at_css(".st-lead").text).to eq("You sign in as dana@example.com. 2 command line sessions are signed in.")
      expect(document.css(".st-group-title").map(&:text)).to eq([ "Profile", "Sign-in", "Command line sessions", "Elsewhere" ])
      expect(document.at_css("nav.st-nav")).to be_nil
      expect(document.at_css("#user_name")["value"]).to eq("Dana Kim")
      expect(document.at_css("#user_email")["value"]).to eq("dana@example.com")
      expect(document.at_css("[data-copy-text-value='#{user.uuid}'] button").text.squish).to eq("Copy user ID")
      expect(group("sign-in").at_css("a[href='#{account_password_path}']").text.squish).to include("Password", "Change")
    end

    it "keeps the Unsaved changes bar and the current password field out of sight until something is typed" do
      get account_path

      expect(document.at_css(".st-draft-bar")["hidden"]).not_to be_nil
      expect(document.at_css("#user_current_password").parent["hidden"]).not_to be_nil
      expect(document.at_css("form[action='#{account_path}'] dialog#settings_leave_dialog")).to be_present
    end

    it "points to notifications, and to instance settings only for a Logister admin" do
      get account_path
      expect(document.at_css(".st-main a[href='#{projects_path}']").text).to include("Notifications", "Settings › My notifications")
      expect(document.at_css(".st-main a[href='#{admin_installation_path}']")).to be_nil

      user.update!(application_admin: true)
      get account_path
      expect(document.at_css(".st-main a[href='#{admin_installation_path}']").text).to include("Instance settings", "You are a Logister admin")
    end

    it "links to itself from the top bar, named by the person's name or else their email" do
      get account_path
      expect(document.at_css("nav a[href='#{account_path}']").text.squish).to eq("My account")
      expect(document.css("nav details summary span.truncate").last.text.squish).to eq("Dana Kim")

      user.update!(name: nil)
      get account_path
      expect(document.css("nav details summary span.truncate").last.text.squish).to eq("dana@example.com")
    end
  end

  describe "the command line sessions" do
    it "says what each session may reach, when it was last used and when it ends" do
      harbor = create(:project, user: user, name: "Harbor API")
      create(:cli_access_token, user: user, name: "Dana's MacBook", last_used_at: 2.hours.ago, expires_at: Time.utc(2027, 1, 14, 12))
      create(:cli_access_token, :project_limited, user: user, project: harbor, name: "Build server",
                                                  scopes: %w[projects:read events:read artifacts:write])

      travel_to(Time.utc(2027, 1, 1)) { get account_path }

      rows = group("cli-sessions").css("[data-cli-session-state='active']").to_h { |row| [ row.at_css(".st-row-title").text, row.at_css(".st-row-sub-text").inner_html ] }
      expect(rows["Dana's MacBook"]).to include("All your projects · last used", "ends", "Jan 14, 2027", "Reads all data")
      expect(rows["Build server"]).to include("Harbor API only · never used", "Reads projects and events · uploads mapping and symbol files")
    end

    it "names only projects the person can still open" do
      left = create(:project, name: "Left Behind")
      membership = create(:project_membership, project: left, user: user, role: :viewer)
      create(:cli_access_token, :project_limited, user: user, project: left)
      projects = %w[Alpha Beta Gamma].map { |name| create(:project, user: user, name: name) }
      create(:cli_access_token, user: user, all_projects: false, allowed_project_ids: projects.map(&:id))
      membership.destroy!

      get account_path

      expect(response.body).not_to include("Left Behind")
      expect(group("cli-sessions").text).to include("None of your current projects", "Alpha, Beta and 1 other project only")
    end

    it "never shows a token or anyone else's session" do
      mine = create(:cli_access_token, user: user, name: "Work laptop")
      theirs = create(:cli_access_token, name: "Someone else's terminal")

      get account_path

      expect(response.body).to include("Work laptop", "Tokens are never shown here.")
      expect(response.body).not_to include(mine.token_digest, mine.plain_token, theirs.token_digest, "Someone else's terminal")
    end

    it "says what stops and what stays before one session or all of them are signed out" do
      mine = create(:cli_access_token, user: user, name: "Work laptop")
      create(:cli_access_token, user: user)

      get account_path

      one = document.at_css("form[action='#{account_cli_session_path(mine.uuid)}']")
      dialog = document.at_css("dialog##{one['data-confirm-dialog']}")
      expect(one.at_css("input[name='_method']")["value"]).to eq("delete")
      expect(one.at_css("button").text.squish).to eq("Sign out Work laptop")
      expect(dialog.at_css("h2").text).to eq("Sign out Work laptop?")
      expect(dialog.at_css(".st-fact-stops dd").text).to include("loses access to Logister at once", "logister auth login")
      expect(dialog.at_css(".st-fact-stays dd").text).to eq("You stay signed in here, and so does your other session.")

      all = document.at_css("form[action='#{account_cli_sessions_path}']")
      dialog = document.at_css("dialog##{all['data-confirm-dialog']}")
      expect(dialog.at_css(".st-fact-stops dd").text).to include("2 terminals lose access to Logister at once")
      expect(dialog.at_css(".st-fact-stays dd").text).to eq("You stay signed in here. API keys keep sending data.")
    end

    it "shows how to create a session when none is signed in" do
      get account_path

      expect(document.at_css(".st-lead").text).to end_with("No command line session is signed in.")
      expect(group("cli-sessions").text).to include("No command line session is signed in", "logister auth login")
      expect(document.at_css("[data-copy-text-value='logister auth login'] button").text.squish).to eq("Copy command")
      expect(document.at_css("form[action='#{account_cli_sessions_path}']")).to be_nil
      expect(group("ended-cli-sessions")).to be_nil
    end

    it "keeps sessions that ended in the last 30 days within reach" do
      create(:cli_access_token, :revoked, user: user, name: "Old laptop", revoked_at: 2.days.ago)
      create(:cli_access_token, user: user, name: "Expired shell").update_columns(expires_at: 3.days.ago)
      create(:cli_access_token, user: user, name: "Long-ended terminal").update_columns(revoked_at: 31.days.ago)

      get account_path

      ended = group("ended-cli-sessions")
      expect(ended.at_css("summary").text.squish).to include("Recently ended sessions", "2")
      expect(ended.css("[data-cli-session-state]").to_h { |row| [ row.at_css(".st-row-title").text, row["data-cli-session-state"] ] })
        .to eq("Old laptop" => "revoked", "Expired shell" => "expired")
      expect(ended.text).to include("Signed out", "Expired", "never used")
      expect(response.body).not_to include("Long-ended terminal")
    end

    it "bounds both lists, and still counts every session" do
      now = Time.current
      27.times { |index| create(:cli_access_token, user: user, name: "Active #{index}.", created_at: now - index.minutes) }
      12.times { |index| create(:cli_access_token, user: user, name: "Ended #{index}.", revoked_at: now - index.minutes) }

      get account_path

      expect(document.css("[data-cli-session-state='active']").size).to eq(25)
      expect(document.css("[data-cli-session-state='revoked']").size).to eq(10)
      expect(response.body).to include("Active 0.", "Ended 0.")
      expect(response.body).not_to include("Active 26.", "Ended 11.")
      expect(document.at_css(".st-lead").text).to include("27 command line sessions are signed in.")
      expect(response.body).to include("Showing the 25 most recent of 27.", "Showing the 10 that ended last.", "Sign out 27 sessions")
    end
  end

  describe "PATCH /account" do
    def save(**profile)
      patch account_path, params: { user: profile }
    end

    it "saves a new name without asking for the password" do
      save(name: "  Dana K. ", email: user.email, current_password: "")

      expect(response).to redirect_to(account_path)
      expect(response).to have_http_status(:see_other)
      expect(user.reload.name).to eq("Dana K.")

      follow_redirect!
      expect(banner).to eq("Your name is saved Logister shows you as Dana K. from now on.")
    end

    it "holds a new email until the link sent to it is opened, and says so meanwhile" do
      perform_enqueued_jobs { save(name: "Dana K.", email: " New@Example.com ", current_password: password) }

      expect(user.reload).to have_attributes(email: "dana@example.com", unconfirmed_email: "new@example.com", name: "Dana K.")
      follow_redirect!
      expect(banner).to eq("We sent a link to new@example.com Open it to finish changing your email. Until then you sign in as dana@example.com. Your name is saved.")

      get account_path
      expect(document.at_css(".st-banner-info").text).to include("Waiting for you to confirm new@example.com", "You sign in as dana@example.com until")
      expect(document.at_css("#user_email")["value"]).to eq("dana@example.com")

      link = ActionMailer::Base.deliveries.find { |mail| mail.to == [ "new@example.com" ] }.body.encoded[/confirmation_token=([\w-]+)/, 1]
      get user_confirmation_path(confirmation_token: link)
      expect(user.reload).to have_attributes(email: "new@example.com", unconfirmed_email: nil)
      get account_path
      expect(document.at_css(".st-banner-info")).to be_nil
      expect(document.at_css(".st-lead").text).to start_with("You sign in as new@example.com.")
    end

    it "sends the link again when the waiting address is typed again, as the page says" do
      user.update!(email: "new@example.com")
      ActionMailer::Base.deliveries.clear

      perform_enqueued_jobs { save(name: user.name, email: "new@example.com", current_password: password) }

      expect(response).to redirect_to(account_path)
      expect(ActionMailer::Base.deliveries.map(&:to)).to include([ "new@example.com" ])
      expect(user.reload.unconfirmed_email).to eq("new@example.com")
    end

    {
      "without the current password" => [ { current_password: "" }, "current_password", "Type your current password. Nothing was saved." ],
      "with a wrong current password" => [ { current_password: "not-the-password" }, "current_password", "That isn’t your current password. Nothing was saved." ],
      "to something that is not an address" => [ { email: "nope", current_password: "correct-horse-battery" }, "email", "That isn’t a complete email address, like name@example.com. Nothing was saved." ],
      "to nothing" => [ { email: "", current_password: "correct-horse-battery" }, "email", "Type an email address. Nothing was saved." ]
    }.each do |attempt, (fields, refused_field, message)|
      it "refuses to change the email #{attempt}, and saves nothing" do
        save(name: "Someone Else", email: "new@example.com", **fields)

        expect(response).to have_http_status(:unprocessable_content)
        expect(user.reload).to have_attributes(name: "Dana Kim", email: "dana@example.com", unconfirmed_email: nil)
        input = document.at_css("#user_#{refused_field}")
        expect(input["aria-invalid"]).to eq("true")
        expect(document.at_css("##{input['aria-describedby'].split.first}[role='alert'][data-landing-target='message']").text).to eq(message)
        # What was typed is kept and still counts as unsaved; the password is not sent back.
        expect(document.at_css("#user_name")["value"]).to eq("Someone Else")
        expect(document.at_css(".st-draft-bar")["hidden"]).to be_nil
        expect(document.at_css("#user_current_password")["value"]).to be_nil
        expect(document.at_css("#user_current_password").parent["hidden"]).to be_nil
        # The rest of the page still says what is saved.
        expect(document.at_css(".st-lead").text).to start_with("You sign in as dana@example.com.")
        expect(document.css("nav details summary span.truncate").last.text.squish).to eq("Dana Kim")
      end
    end

    it "refuses an address another account uses" do
      create(:user, email: "taken@example.com")

      save(name: user.name, email: "taken@example.com", current_password: password)

      expect(response).to have_http_status(:unprocessable_content)
      expect(document.at_css("#account_email_error").text).to eq("Another account already uses that address. Type a different one. Nothing was saved.")
    end

    it "refuses a name that is too long" do
      save(name: "x" * 101, email: user.email)

      expect(response).to have_http_status(:unprocessable_content)
      expect(document.at_css("#account_name_error").text).to eq("Use at most 100 characters. Nothing was saved.")
      expect(user.reload.name).to eq("Dana Kim")
    end

    it "changes nothing else, whatever is sent" do
      save(name: "Dana Kim", application_admin: "1", password: "another-long-password", password_confirmation: "another-long-password")

      expect(user.reload).not_to be_application_admin
      expect(user.valid_password?(password)).to be(true)
    end
  end

  describe "DELETE /account/cli-sessions/:uuid" do
    it "signs one session out and says what happens next" do
      token = create(:cli_access_token, user: user, name: "Work laptop")
      create(:cli_access_token, user: user)

      delete account_cli_session_path(token.uuid)

      expect(response).to have_http_status(:see_other)
      expect(response).to redirect_to(account_path)
      expect(token.reload.revoked_at).to be_present
      follow_redirect!
      expect(banner).to eq("Work laptop is signed out That terminal must run logister auth login before it can use Logister again. 1 other command line session is still signed in.")
      expect(group("ended-cli-sessions").text).to include("Work laptop", "Signed out")
    end

    it "signs out a session limited to a project the person has since left" do
      membership = create(:project_membership, user: user, role: :viewer)
      token = create(:cli_access_token, :project_limited, user: user, project: membership.project)
      membership.destroy!

      delete account_cli_session_path(token.uuid)

      expect(response).to redirect_to(account_path)
      expect(token.reload.revoked_at).to be_present
    end

    it "leaves the time a session ended alone when it had already ended" do
      revoked_at = 2.days.ago
      token = create(:cli_access_token, user: user, name: "Old laptop", revoked_at: revoked_at)

      delete account_cli_session_path(token.uuid)

      expect(token.reload.revoked_at).to be_within(0.001).of(revoked_at)
      follow_redirect!
      expect(banner).to start_with("Old laptop had already ended Nothing changed.")
    end

    it "does not find another person's session" do
      token = create(:cli_access_token)

      delete account_cli_session_path(token.uuid)

      expect(response).to have_http_status(:not_found)
      expect(token.reload.revoked_at).to be_nil
    end
  end

  describe "DELETE /account/cli-sessions" do
    it "signs out every active session of this person and no others" do
      active = create_list(:cli_access_token, 2, user: user)
      expired = create(:cli_access_token, user: user)
      expired.update_columns(expires_at: 1.minute.ago)
      revoked_at = 2.days.ago
      revoked = create(:cli_access_token, user: user, revoked_at: revoked_at)
      theirs = create(:cli_access_token)

      delete account_cli_sessions_path

      expect(response).to have_http_status(:see_other)
      expect(response).to redirect_to(account_path)
      expect(active.map { |token| token.reload.revoked_at }).to all(be_present)
      expect(expired.reload.revoked_at).to be_nil
      expect(revoked.reload.revoked_at).to be_within(0.001).of(revoked_at)
      expect(theirs.reload.revoked_at).to be_nil
      follow_redirect!
      expect(banner).to eq("2 command line sessions are signed out Each terminal must run logister auth login before it can use Logister again. You are still signed in here.")
    end

    it "says nothing changed when no session was signed in" do
      delete account_cli_sessions_path

      follow_redirect!
      expect(banner).to eq("No command line session was signed in Nothing changed.")
    end
  end

  describe "signing sessions out without leaving the page" do
    def redrawn
      Nokogiri::HTML.fragment(response.body).css("turbo-stream").to_h do |stream|
        [ stream["target"], Nokogiri::HTML.fragment(stream.at_css("template").inner_html) ]
      end
    end

    it "redraws the count and the list, with what happened above it, and leaves the profile form alone" do
      token = create(:cli_access_token, user: user, name: "Work laptop")
      create(:cli_access_token, user: user, name: "Build server")

      delete account_cli_session_path(token.uuid), as: :turbo_stream

      expect(response).to have_http_status(:ok)
      expect(token.reload.revoked_at).to be_present
      expect(redrawn.keys).to eq([ "account-lead", "account-cli-sessions" ])
      expect(redrawn["account-lead"].text).to eq("You sign in as dana@example.com. 1 command line session is signed in.")
      list = redrawn["account-cli-sessions"]
      expect(list.at_css(".st-banner-success[data-landing-target='message']").text).to include("Work laptop is signed out")
      expect(list.css("[data-cli-session-state='active'] .st-row-title").map(&:text)).to eq([ "Build server" ])
      expect(list.at_css("#ended-cli-sessions").text).to include("Work laptop")

      # The banner was shown already, so the next page does not repeat it.
      get account_path
      expect(document.at_css(".st-banner-success")).to be_nil
    end

    it "ends on the empty state when every session is signed out" do
      create_list(:cli_access_token, 2, user: user)

      delete account_cli_sessions_path, as: :turbo_stream

      expect(redrawn["account-lead"].text).to end_with("No command line session is signed in.")
      expect(redrawn["account-cli-sessions"].text).to include("2 command line sessions are signed out", "No command line session is signed in")
    end
  end

  describe "the addresses My account replaced" do
    %w[/profile /profile/edit /users/edit /account/security].each do |old_address|
      it "sends #{old_address} to /account" do
        get old_address

        expect(response).to have_http_status(:moved_permanently)
        expect(response).to redirect_to("/account")
      end
    end

    it "no longer takes changes at the old addresses" do
      { patch: "/profile", put: "/users", delete: "/profile/cli-access-tokens" }.each do |verb, address|
        sign_in user
        public_send(verb, address, params: { user: { name: "Nope", current_password: password } })
        expect(response).to have_http_status(:not_found)
      end

      expect(user.reload.name).to eq("Dana Kim")
    end
  end

  describe "someone signed out" do
    before { sign_out user }

    it "is sent to sign in from an old address, then lands on My account" do
      get "/profile"
      follow_redirect!
      expect(response).to redirect_to(new_user_session_path)

      post user_session_path, params: { user: { email: user.email, password: password }, "cf-turnstile-response" => "mocked" }
      expect(response).to redirect_to(account_path)
    end

    it "changes nothing" do
      token = create(:cli_access_token, user: user)

      patch account_path, params: { user: { name: "Nope" } }
      expect(response).to redirect_to(new_user_session_path)
      delete account_cli_session_path(token.uuid)
      expect(response).to redirect_to(new_user_session_path)
      delete account_cli_sessions_path
      expect(response).to redirect_to(new_user_session_path)

      expect(user.reload.name).to eq("Dana Kim")
      expect(token.reload.revoked_at).to be_nil
    end
  end
end
