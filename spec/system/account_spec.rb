# frozen_string_literal: true

require "rails_helper"

# My account and its Change password task in a real browser. What each page and
# save says is covered in spec/requests/users.
RSpec.describe "My account in a browser", type: :system do
  let(:password) { "correct-horse-battery" }
  let(:new_password) { "a-brand-new-password" }
  let(:user) { create(:user, name: "Dana Kim", email: "dana@example.com", password: password, password_confirmation: password) }

  before { sign_in user }

  def severe_console_messages
    page.driver.browser.logs.get(:browser).select { |entry| entry.level == "SEVERE" }.map(&:message)
  end

  def expect_page_to_fit_viewport
    widths = page.evaluate_script("(() => { const root = document.scrollingElement; return [root.scrollWidth, root.clientWidth] })()")

    expect(widths.first).to be <= widths.last
  end

  def as_phone
    page.driver.browser.execute_cdp("Emulation.setDeviceMetricsOverride", width: 390, height: 844, deviceScaleFactor: 1, mobile: true)
    yield
  ensure
    page.driver.browser.execute_cdp("Emulation.clearDeviceMetricsOverride")
  end

  def fill_in_passwords(current: password, new: new_password, again: new)
    fill_in "Current password", with: current
    fill_in "New password", with: new, exact: true
    fill_in "New password again", with: again
  end

  describe "the Change password task" do
    it "opens from My account, changes the password and says what that did" do
      visit account_path
      click_link "Password"
      expect(page).to have_current_path(account_password_path)
      expect(page).to have_css("h1.st-task-title:focus", text: "Change your password")
      expect(page).to have_no_css("#nav-menu-panel")

      fill_in_passwords
      click_button "Change password"

      expect(page).to have_current_path(account_path)
      expect(page).to have_css(".st-banner-success:focus", text: "Your password is changed")
      expect(page).to have_css(".st-banner-success", text: "You stay signed in here, and every other browser is signed out.")
      expect(user.reload.valid_password?(new_password)).to be(true)

      page.refresh
      expect(page).to have_css("h1", text: "My account")
      expect(page).to have_no_css(".st-banner-success")
      expect(severe_console_messages).to be_empty
    end

    it "stays on the task when the current password is wrong, with focus on why" do
      visit account_password_path
      fill_in_passwords(current: "not-the-password")
      click_button "Change password"

      expect(page).to have_css("#account_current_password_error:focus", text: "That isn’t your current password. Nothing was changed.")
      expect(page).to have_css("#user_current_password[aria-invalid='true']")
      expect(page).to have_no_css("dialog[open]")
      expect(page).to have_field("New password", with: "", exact: true)
      expect(user.reload.valid_password?(password)).to be(true)

      fill_in_passwords
      click_button "Change password"
      expect(page).to have_css(".st-banner-success:focus", text: "Your password is changed")
    end

    it "leaves at once from Exit when nothing was typed" do
      visit account_password_path
      click_link "Exit to My account"

      expect(page).to have_current_path(account_path)
      expect(page).to have_css("h1", text: "My account")
    end

    it "asks before Exit or Cancel throws away what was typed" do
      visit account_password_path
      fill_in "Current password", with: password

      click_link "Exit to My account"
      expect(page).to have_css("dialog#settings_leave_dialog[open]", text: "Leave without saving?")
      click_button "Keep editing"
      expect(page).to have_no_css("dialog[open]")
      expect(page).to have_current_path(account_password_path)
      expect(page).to have_field("Current password", with: password)

      click_link "Cancel"
      expect(page).to have_css("dialog#settings_leave_dialog[open]")
      click_button "Leave without saving"
      expect(page).to have_current_path(account_path)
      expect(user.reload.valid_password?(password)).to be(true)
      expect(severe_console_messages).to be_empty
    end
  end

  describe "signing command line sessions out" do
    let!(:laptop) { create(:cli_access_token, user: user, name: "Work laptop") }
    let!(:build_server) { create(:cli_access_token, user: user, name: "Build server") }

    it "asks first, then signs out only the one that was chosen" do
      visit account_path
      click_button "Sign out Work laptop"

      dialog = find("dialog[open]", text: "Sign out Work laptop?")
      expect(dialog).to have_text("That terminal loses access to Logister at once. It must run logister auth login to sign in again.")
      expect(dialog).to have_css("button:focus", text: "Keep it signed in")
      click_button "Keep it signed in"
      expect(page).to have_no_css("dialog[open]")
      expect(laptop.reload).to be_active

      click_button "Sign out Work laptop"
      click_button "Sign out session"

      expect(page).to have_css(".st-banner-success:focus", text: "Work laptop is signed out")
      expect(page).to have_no_button("Sign out Work laptop")
      expect(page).to have_button("Sign out Build server")
      expect(page).to have_css(".st-lead", text: "1 command line session is signed in.")
      expect(laptop.reload).not_to be_active
      expect(build_server.reload).to be_active

      find("summary", text: "Recently ended sessions").click
      expect(page).to have_css("#ended-cli-sessions .st-row-title", text: "Work laptop")
      expect(severe_console_messages).to be_empty
    end

    it "signs them all out" do
      visit account_path
      click_button "Sign out all sessions"
      expect(page).to have_css("dialog[open]", text: "2 terminals lose access to Logister at once.")
      click_button "Sign out 2 sessions"

      expect(page).to have_css(".st-banner-success:focus", text: "2 command line sessions are signed out")
      expect(page).to have_text("No command line session is signed in")
      expect(page).to have_no_button("Sign out all sessions")
      expect([ laptop, build_server ].map { |session| session.reload.active? }).to eq([ false, false ])
    end

    it "keeps showing dates in the reader's time zone after the list is redrawn" do
      build_server.update_columns(expires_at: Time.utc(2030, 1, 14, 22))
      page.driver.browser.execute_cdp("Emulation.setTimezoneOverride", timezoneId: "Asia/Tokyo")

      visit account_path
      expect(page).to have_css("#cli-sessions time", text: "Jan 15, 2030")
      click_button "Sign out Work laptop"
      click_button "Sign out session"

      expect(page).to have_css(".st-banner-success", text: "Work laptop is signed out")
      expect(page).to have_css("#cli-sessions time", text: "Jan 15, 2030")
    ensure
      page.driver.browser.execute_cdp("Emulation.setTimezoneOverride", timezoneId: "")
    end

    it "keeps a name that is being typed on the same page" do
      visit account_path
      fill_in "Name", with: "Dana K."
      click_button "Sign out Work laptop"
      click_button "Sign out session"

      expect(page).to have_css(".st-banner-success:focus", text: "Work laptop is signed out")
      expect(page).to have_no_css("dialog[open]")
      expect(page).to have_field("Name", with: "Dana K.")
      expect(page).to have_css(".st-draft-bar", text: "You changed the name.")

      click_button "Save changes"
      expect(page).to have_css(".st-banner-success:focus", text: "Your name is saved")
      expect(user.reload.name).to eq("Dana K.")
    end
  end

  describe "name and email" do
    it "asks for the current password only while the email differs from the saved one" do
      visit account_path
      expect(page).to have_no_field("Current password")

      fill_in "Name", with: "Dana K."
      expect(page).to have_css(".st-draft-bar", text: "You changed the name.")
      expect(page).to have_no_field("Current password")

      fill_in "Email", with: "new@example.com"
      expect(page).to have_field("Current password")

      click_link "Discard"
      expect(page).to have_no_css(".st-draft-bar")
      expect(page).to have_no_field("Current password")
      expect(page).to have_field("Email", with: "dana@example.com")

      fill_in "Email", with: "new@example.com"
      fill_in "Current password", with: "not-the-password"
      click_button "Save changes"
      expect(page).to have_css("#account_current_password_error:focus", text: "Nothing was saved.")
      expect(page).to have_field("Email", with: "new@example.com")

      fill_in "Current password", with: password
      click_button "Save changes"
      expect(page).to have_css(".st-banner-success:focus", text: "We sent a link to new@example.com")
      expect(page).to have_css(".st-banner-info", text: "Waiting for you to confirm new@example.com")
      expect(page).to have_field("Email", with: "dana@example.com")
      expect(user.reload).to have_attributes(email: "dana@example.com", unconfirmed_email: "new@example.com", name: "Dana Kim")
    end
  end

  it "fits a phone, in every state that adds something to the page" do
    user.update!(email: "a-much-longer-address-than-most-people-have@mail.example.com")
    create(:cli_access_token, user: user, name: "A-computer-name-long-enough-to-run-past-the-edge-of-a-phone.local")
    create(:cli_access_token, :revoked, user: user, name: "Old laptop")

    as_phone do
      visit account_path
      expect(page).to have_css("h1", text: "My account")
      expect(page).to have_no_css("a.st-back")
      expect_page_to_fit_viewport

      find("summary", text: "Recently ended sessions").click
      expect(page).to have_text("Old laptop")
      fill_in "Email", with: "new@example.com"
      expect(page).to have_css(".st-draft-bar")
      expect_page_to_fit_viewport

      click_link "Discard"
      click_link "Password"
      expect(page).to have_css("h1", text: "Change your password")
      expect(page).to have_link("Exit")
      expect_page_to_fit_viewport
      click_button "Change password"
      expect(page).to have_css("#account_current_password_error:focus")
      expect_page_to_fit_viewport
    end
  end
end
