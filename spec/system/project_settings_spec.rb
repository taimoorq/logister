# frozen_string_literal: true

require "rails_helper"

# What only a browser can show about the project settings: step order, Back and
# Exit, the question before a draft is left, focus after a refusal, the locked
# delete button, and the phone layout. What the server answers, who may open
# what and every message are in the request specs.
RSpec.describe "Project settings in a browser", type: :system do
  let(:owner) { create(:user, name: "Dana Kim", email: "dana@example.com") }
  let(:project) { create(:project, user: owner, name: "Harbor API", slug: "harbor-api") }

  def severe_console_messages
    page.driver.browser.logs.get(:browser).select { |entry| entry.level == "SEVERE" }.map(&:message)
  end

  def expect_page_to_fit_viewport
    widths = page.evaluate_script("(() => { const root = document.scrollingElement; return [root.scrollWidth, root.clientWidth] })()")

    expect(widths.first).to be <= widths.last + 2
  end

  def as_phone
    page.driver.browser.execute_cdp("Emulation.setDeviceMetricsOverride", width: 390, height: 844, deviceScaleFactor: 1, mobile: true)
    yield
  ensure
    page.driver.browser.execute_cdp("Emulation.clearDeviceMetricsOverride")
  end

  def top_of(selector, text:)
    find(selector, text: text).native.rect.y
  end

  before { sign_in_with_completed_tours(owner, "project-settings") }

  describe "General" do
    it "keeps typed changes as a draft until they are saved, and asks before they are lost" do
      visit settings_general_project_path(project)
      expect(page).to have_no_css(".st-draft-bar")

      fill_in "Name", with: "Harbor Bookings"
      expect(page).to have_css(".st-draft-bar", text: "Unsaved changes")
      within("nav[aria-label='Project settings']") { click_link "People" }
      expect(page).to have_css("dialog[open]", text: "Leave without saving?")
      click_button "Keep editing"
      expect(page).to have_field("Name", with: "Harbor Bookings")

      click_button "Save changes"
      expect(page).to have_css(".st-banner-success:focus", text: "Harbor Bookings is saved")
      expect(page).to have_no_css(".st-draft-bar")
      expect(severe_console_messages).to be_empty
    end

    it "archives after the dialog says what that stops" do
      visit settings_general_project_path(project)
      click_button "Archive…"
      expect(page).to have_css("dialog[open]", text: "accepts no new data and sends no alerts")
      click_button "Keep it active"
      expect(project.reload).not_to be_archived

      click_button "Archive…"
      click_button "Archive project"
      expect(page).to have_css(".st-banner-success:focus", text: "Harbor API is archived")
    end

    it "settles a typed name before it archives, so neither is lost by surprise" do
      visit settings_general_project_path(project)
      fill_in "Name", with: "Harbor Bookings"
      click_button "Archive…"
      expect(page).to have_css("dialog[open]", text: "Leave without saving?")
      click_button "Keep editing"
      expect(page).to have_no_css("dialog[open]")
      expect(page).to have_field("Name", with: "Harbor Bookings")

      click_button "Archive…"
      click_button "Leave without saving"
      expect(page).to have_css("dialog[open]", text: "accepts no new data and sends no alerts")
      click_button "Archive project"
      expect(page).to have_css(".st-banner-success:focus", text: "Harbor API is archived")
      expect(page).to have_field("Name", with: "Harbor API")
    end
  end

  describe "the invite task" do
    it "asks before leaving, puts focus on a refusal and ends on the People page" do
      create(:user, email: "lee@example.com")
      visit settings_people_project_path(project)
      click_link "Invite a person"
      expect(page).to have_css("h1:focus", text: "Invite someone to Harbor API")

      fill_in "Email address", with: "nobody@example.com"
      click_link "Exit to People"
      expect(page).to have_css("dialog[open]", text: "Nobody has been given access yet.")
      click_button "Stay here"
      click_button "Give them access"
      expect(page).to have_css("[role='alert']:focus", text: "Harbor API wasn’t shared with that address")
      expect(page).to have_button("Copy the sign-up link")

      fill_in "Email address", with: "lee@example.com"
      choose "Admin"
      click_button "Give them access"
      expect(page).to have_css(".st-banner-success:focus", text: "lee@example.com can now open Harbor API as an admin")
      expect(page).to have_current_path(settings_people_project_path(project))
    end

    it "leaves without a question when nothing was typed" do
      visit settings_people_invite_project_path(project)
      click_link "Cancel"

      expect(page).to have_css("h1", text: "People")
      expect(page).to have_current_path(settings_people_project_path(project))
    end
  end

  describe "People" do
    let!(:membership) { create(:project_membership, project: project, user: create(:user, name: "Sam Reyes", email: "sam@example.com")) }

    it "saves a role when it is chosen and says so in the row" do
      visit settings_people_project_path(project)
      find("select[aria-label='Role of sam@example.com']").select("Admin")

      expect(page).to have_css("[role='status']", text: "Saved. Sam Reyes can now manage keys and people")
      expect(membership.reload).to be_admin
    end

    it "removes a person only after the dialog is confirmed" do
      visit settings_people_project_path(project)
      find("button[aria-label='Remove sam@example.com']").click
      expect(page).to have_css("dialog[open]", text: "Remove sam@example.com from Harbor API?")
      expect(page).to have_css("button:focus", text: "Keep Sam Reyes")
      page.send_keys(:escape)
      expect(page).to have_no_css("dialog[open]")
      expect(page).to have_css("button[aria-label='Remove sam@example.com']:focus")

      find("button[aria-label='Remove sam@example.com']").click
      click_button "Remove Sam Reyes"
      expect(page).to have_css(".st-banner-success:focus", text: "sam@example.com no longer has access")
      expect(page).to have_no_css(".st-row-title", text: "sam@example.com")
    end
  end

  it "moves focus to each message when one save follows another on the same page" do
    %w[sam lee].each { |name| create(:project_membership, project: project, user: create(:user, name: name.capitalize, email: "#{name}@example.com")) }
    visit settings_people_project_path(project)

    %w[sam lee].each do |name|
      find("button[aria-label='Remove #{name}@example.com']").click
      click_button "Remove #{name.capitalize}"
      expect(page).to have_css(".st-banner-success:focus", text: "#{name}@example.com no longer has access")
    end
    expect(page).to have_css(".st-banner", count: 1)
  end

  describe "the create a key task" do
    it "names the key, shows it once and does not come back to it" do
      visit settings_keys_project_path(project)
      click_link "Create a key"
      expect(page).to have_css("[aria-current='step']", text: "Name it")

      fill_in "Name", with: "production"
      click_link "Exit to API keys"
      expect(page).to have_css("dialog[open]", text: "No key has been created yet.")
      click_button "Stay here"

      click_button "Create key"
      expect(page).to have_css("h1:focus", text: "Copy your key now")
      expect(page).to have_css("[aria-current='step']", text: "Copy it")
      expect(page).to have_no_link("Back")
      token = find(".settings-secret code").text

      click_button "Done"
      expect(page).to have_css("h1", text: "Copy your key now") # the box is not ticked
      click_link "Exit to API keys"
      expect(page).to have_css("dialog[open]", text: "Leave without storing the key?")
      click_button "Stay here"

      check "I’ve stored the key somewhere safe"
      click_button "Done"
      expect(page).to have_css(".st-row-title", text: "production")

      page.go_back
      expect(page).to have_no_text(token)
      expect(page).to have_css("h1", text: "API keys")
    end

    it "revokes through the dialog" do
      create(:api_key, project: project, user: owner, name: "production")
      visit settings_keys_project_path(project)
      find("button[aria-label='Revoke production']").click
      expect(page).to have_css("dialog[open]", text: "has no other active key")
      click_button "Revoke key"

      expect(page).to have_css(".st-banner-success:focus", text: "production is revoked")
      expect(page).to have_css(".st-row-title", text: "Revoked keys")
    end
  end

  describe "the delete task" do
    it "unlocks its button when the slug matches and ends on the progress page" do
      visit settings_general_project_path(project)
      click_link "Delete…"
      expect(page).to have_css("h1:focus", text: "Delete Harbor API")
      expect(page).to have_button("Delete Harbor API forever", disabled: true)

      fill_in "Type harbor-api to confirm", with: "harbor"
      expect(page).to have_button("Delete Harbor API forever", disabled: true)
      click_link "Cancel"
      expect(page).to have_css("dialog[open]", text: "Leave without deleting?")
      click_button "Stay here"

      fill_in "Type harbor-api to confirm", with: "harbor-api"
      click_button "Delete Harbor API forever"
      expect(page).to have_css("h1", text: "Harbor API is being deleted")
      expect(page).to have_css("[data-stage='archives'][data-state='current']")
    end

    it "follows the deletion by itself" do
      stub_const("ProjectPurgesController::REFRESH_INTERVAL", 200)
      purge = Logister::ProjectPurgeRequest.new(project: project, requested_by: owner, enqueue: false).call
      visit project_purge_path(purge)
      expect(page).to have_css("[data-stage='archives'][data-state='current']")

      purge.steps.find_by!(store_name: "archives").update!(status: "failed")
      purge.update!(status: "failed", current_step: "archives")

      expect(page).to have_css("[role='alert']", text: "Deletion paused while removing archives from storage")
      click_button "Continue deletion"
      expect(page).to have_no_css("[role='alert']")
      expect(page).to have_css("[data-stage='archives'][data-state='current']")
    end
  end

  describe "on a phone" do
    it "uses the overview's rows as the navigation and links back to it" do
      visit settings_project_path(project)
      as_phone do
        expect(page).to have_no_css("nav[aria-label='Project settings']")
        expect_page_to_fit_viewport
        expect(top_of(".settings-next-actions a", text: "Create a key")).to be < top_of(".settings-next-actions a", text: "See the setup guide")

        find(".st-row-link", text: "People").click
        expect(page).to have_css("h1", text: "People")
        expect_page_to_fit_viewport
        click_link "Back to Settings"
        expect(page).to have_css("h1", text: "Settings")
      end
    end

    it "fits every page and task, with the main button first" do
      create(:project_membership, project: project, user: create(:user, email: "a.very.long.address.for.a.person@subsidiary.example.com"))
      create(:api_key, project: project, user: owner, name: "production")
      paths = [
        settings_general_project_path(project), settings_people_project_path(project), settings_keys_project_path(project),
        settings_source_project_path(project), settings_links_project_path(project), settings_data_project_path(project),
        settings_notifications_project_path(project), settings_keys_new_project_path(project), settings_general_delete_project_path(project)
      ]
      as_phone do
        visit settings_people_invite_project_path(project)
        expect(top_of(".st-task-primary button", text: "Give them access")).to be < top_of("a", text: "Cancel")
        paths.each do |path|
          visit path
          expect(page).to have_css("h1")
          expect_page_to_fit_viewport
        end
      end
    end
  end
end
