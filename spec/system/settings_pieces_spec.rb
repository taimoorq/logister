# frozen_string_literal: true

require "rails_helper"

# What the shared settings pieces do that only a browser can show: where
# keyboard focus goes, what Stimulus does as fields change, and how the pieces
# lay out on a phone. What the server renders is covered in
# spec/requests/dev/settings_kit_spec.rb and spec/helpers/settings_ui_helper_spec.rb.
RSpec.describe "Settings pieces in a browser", type: :system do
  def severe_console_messages
    page.driver.browser.logs.get(:browser).select { |entry| entry.level == "SEVERE" }.map(&:message)
  end

  def box(selector)
    page.evaluate_script(<<~JS, selector)
      (() => {
        const rect = document.querySelector(arguments[0]).getBoundingClientRect()
        return { top: rect.top, bottom: rect.bottom, left: rect.left, right: rect.right, width: rect.width }
      })()
    JS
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

  before { sign_in users(:one) }

  describe "the removal dialog" do
    it "takes keyboard focus when it opens, closes on Escape and gives focus back" do
      visit dev_settings_kit_page_path
      click_button "Remove"

      expect(page).to have_css("dialog#kit_remove_sam[open]")
      expect(page).to have_css("#kit_remove_sam button:focus", text: "Keep Sam")
      expect(page.evaluate_script("document.querySelector('#kit_remove_sam').matches(':modal')")).to be(true)

      page.send_keys(:tab)
      expect(page).to have_css("#kit_remove_sam button:focus", text: "Remove Sam")

      page.send_keys(:escape)
      expect(page).to have_no_css("dialog#kit_remove_sam[open]")
      expect(page).to have_css("form[data-confirm-dialog='kit_remove_sam'] button:focus", text: "Remove")
      expect(page).to have_no_css(".st-banner-success")
      expect(page).to have_current_path(dev_settings_kit_page_path)
      expect(severe_console_messages).to be_empty
    end

    it "closes without removing from its keep button and from a click outside it" do
      visit dev_settings_kit_page_path

      click_button "Remove"
      click_button "Keep Sam"
      expect(page).to have_no_css("dialog#kit_remove_sam[open]")
      expect(page).to have_css("form[data-confirm-dialog='kit_remove_sam'] button:focus")

      click_button "Remove"
      expect(page).to have_css("dialog#kit_remove_sam[open]")
      page.driver.browser.action.move_to_location(8, 8).click.perform
      expect(page).to have_no_css("dialog#kit_remove_sam[open]")
      expect(page).to have_no_css(".st-banner-success")
    end

    it "submits the form it was opened for when the removal is confirmed" do
      visit dev_settings_kit_page_path
      click_button "Remove"
      click_button "Remove Sam"

      expect(page).to have_css(".st-banner-success:focus", text: "Sam no longer has access to Harbor API")
      expect(page).to have_no_css("dialog[open]")
      expect(severe_console_messages).to be_empty
    end

    # The browser reports a close on its next frame, which a busy page draws late.
    it "takes the second answer when it is asked again before the first close was reported" do
      visit dev_settings_kit_page_path
      page.execute_script(<<~JS)
        const dialog = document.getElementById("kit_remove_sam")
        const [keep, remove] = dialog.querySelectorAll(".st-dialog-actions button")
        const opener = document.querySelector("form[data-confirm-dialog='kit_remove_sam'] button")
        opener.click()
        keep.click()
        opener.click()
        requestAnimationFrame(() => requestAnimationFrame(() => remove.click()))
      JS

      expect(page).to have_css(".st-banner-success", text: "Sam no longer has access to Harbor API")
      expect(page).to have_no_css("dialog[open]")
      expect(severe_console_messages).to be_empty
    end

    it "keeps its confirm button locked until the phrase is typed" do
      visit dev_settings_kit_page_path
      click_button "Delete…"

      expect(page).to have_css("#kit_delete_project_phrase:focus")
      expect(page).to have_button("Delete project", disabled: true)

      fill_in "Type harbor-api to confirm", with: "harbor"
      expect(page).to have_button("Delete project", disabled: true)
      page.send_keys(:enter)
      expect(page).to have_css("dialog#kit_delete_project[open]")

      page.send_keys(:escape)
      expect(page).to have_no_css("dialog#kit_delete_project[open]")
      click_button "Delete…"
      expect(page).to have_field("Type harbor-api to confirm", with: "")

      fill_in "Type harbor-api to confirm", with: " Harbor-API "
      expect(page).to have_button("Delete project", disabled: false)
      page.send_keys(:enter)
      expect(page).to have_css(".st-banner-success", text: "Nothing was deleted")
    end

    it "leaves a form that only has turbo_confirm to the browser's own confirm" do
      project = create(:project, user: users(:one))
      key = create(:api_key, project: project, user: users(:one))
      sign_in_with_completed_tours(users(:one), "project-setup")
      visit setup_step_project_path(project, group: "receive_data", step: "api_key")

      message = dismiss_confirm { click_button "Revoke" }
      expect(message).to start_with("Revoke this API key?")
      expect(key.reload).to be_active

      accept_confirm { click_button "Revoke" }
      expect(page).to have_text("API key revoked.")
      expect(page).to have_current_path(setup_step_project_path(project, group: "receive_data", step: "api_key"))
      expect(key.reload).not_to be_active
    end
  end

  describe "the Unsaved changes bar" do
    it "appears when a field changes, says what changed and Discard puts it back" do
      visit dev_settings_kit_page_path
      expect(page).to have_no_css(".st-draft-bar")

      fill_in "Name", with: "Harbor API v2"
      expect(page).to have_css(".st-draft-bar", text: "Unsaved changes")
      expect(page).to have_css(".st-draft-summary", text: "You changed the name.")

      fill_in "Description", with: "A new description."
      expect(page).to have_css(".st-draft-summary", text: "You changed the name and the description.")

      click_link "Discard"
      expect(page).to have_no_css(".st-draft-bar")
      expect(page).to have_field("Name", with: "Harbor API")
      expect(page).to have_css("#draft_name:focus")
      expect(page).to have_no_css("dialog[open]")
      expect(page).to have_current_path(dev_settings_kit_page_path)

      fill_in "Name", with: "Harbor API v2"
      expect(page).to have_css(".st-draft-bar")
      fill_in "Name", with: "Harbor API"
      expect(page).to have_no_css(".st-draft-bar")
      expect(severe_console_messages).to be_empty
    end

    it "asks before a link leaves a draft and keeps the draft when told to" do
      visit dev_settings_kit_page_path
      fill_in "Name", with: "Harbor API v2"
      within("nav.st-nav") { click_link "API keys" }

      expect(page).to have_css("dialog#settings_leave_dialog[open]", text: "Leave without saving?")
      expect(page).to have_css("#settings_leave_dialog button:focus", text: "Keep editing")

      page.send_keys(:escape)
      expect(page).to have_no_css("dialog[open]")
      expect(page).to have_css("nav.st-nav a:focus", text: "API keys")
      expect(page).to have_current_path(dev_settings_kit_page_path)
      expect(page).to have_field("Name", with: "Harbor API v2")
      expect(page).to have_css(".st-draft-bar")

      within("nav.st-nav") { click_link "API keys" }
      click_button "Keep editing"
      expect(page).to have_no_css("dialog[open]")
      expect(page).to have_current_path(dev_settings_kit_page_path)

      within("nav.st-nav") { click_link "API keys" }
      click_button "Leave without saving"
      expect(page).to have_current_path(dev_settings_kit_task_path("name"))
      expect(severe_console_messages).to be_empty
    end

    it "leaves focus in a field that was reached before the browser reported the close" do
      visit dev_settings_kit_page_path
      fill_in "Name", with: "Harbor API v2"
      within("nav.st-nav") { click_link "API keys" }
      expect(page).to have_css("dialog#settings_leave_dialog[open]")

      focused = page.evaluate_async_script(<<~JS)
        const done = arguments[arguments.length - 1]
        const dialog = document.querySelector("#settings_leave_dialog")
        dialog.addEventListener("close", () => requestAnimationFrame(() => done(document.activeElement.id)), { once: true })
        dialog.close("cancel")
        document.querySelector("#draft_name").focus()
      JS

      expect(focused).to eq("draft_name")
    end

    it "does not ask when nothing changed, or when the draft is being saved" do
      visit dev_settings_kit_page_path
      within("nav.st-nav") { click_link "API keys" }
      expect(page).to have_current_path(dev_settings_kit_task_path("name"))

      visit dev_settings_kit_page_path
      fill_in "Name", with: "Harbor"
      click_button "Save changes"

      expect(page).to have_css(".st-banner-success:focus", text: "Harbor is saved")
      expect(page).to have_no_css("dialog[open]")
      expect(page).to have_no_css(".st-draft-bar")
    end

    it "asks the browser to hold a reload or a closed tab only while a draft exists" do
      held = "(() => { const event = new Event('beforeunload', { cancelable: true }); window.dispatchEvent(event); return event.defaultPrevented })()"
      visit dev_settings_kit_page_path
      expect(page).to have_css("form[data-controller='draft']")
      expect(page.evaluate_script(held)).to be(false)

      fill_in "Name", with: "Harbor API v2"
      expect(page).to have_css(".st-draft-bar")
      expect(page.evaluate_script(held)).to be(true)

      click_link "Discard"
      expect(page).to have_no_css(".st-draft-bar")
      expect(page.evaluate_script(held)).to be(false)
    end

    it "stays up after a refused save, with focus on what went wrong" do
      visit dev_settings_kit_page_path
      fill_in "Name", with: ""
      fill_in "Description", with: "Typed and not lost."
      click_button "Save changes"

      expect(page).to have_css(".st-banner-danger:focus", text: "The name was not saved")
      expect(page).to have_css(".st-draft-bar", text: "These changes are not saved yet.")
      expect(page).to have_field("Description", with: "Typed and not lost.")

      click_link "Discard"
      expect(page).to have_field("Name", with: "Harbor API")
      expect(page).to have_no_css(".st-draft-bar")
      expect(page).to have_no_css("dialog[open]")
      expect(page).to have_no_css(".st-banner-danger")
    end
  end

  describe "a control that saves at once" do
    it "confirms a flipped switch in its own row" do
      visit dev_settings_kit_page_path
      expect(page).to have_no_css("#kit_related_requests_status .st-saved-message")

      find("#kit_related_requests_switch").click
      expect(page).to have_css("#kit_related_requests_status .st-saved-ok", text: "Saved")
      expect(page).to have_no_css(".st-draft-bar")
      expect(severe_console_messages).to be_empty

      visit dev_settings_kit_page_path
      expect(page).to have_unchecked_field("kit_related_requests_switch")
      expect(page).to have_no_css("#kit_related_requests_status .st-saved-message")
    end

    it "puts a refused choice back and says why in the row" do
      visit dev_settings_kit_page_path
      find("#kit_member_sam_choice").select("Owner")

      expect(page).to have_css("#kit_member_sam_status .st-saved-failed", text: "Not saved. A project has one owner.")
      expect(find("#kit_member_sam_choice").value).to eq("member")

      find("#kit_member_sam_choice").select("Admin")
      expect(page).to have_css("#kit_member_sam_status .st-saved-ok", text: "Saved. Sam can now manage keys and people")
      expect(page).to have_no_css("#kit_member_sam_status .st-saved-failed")
      expect(find("#kit_member_sam_choice").value).to eq("admin")
    end

    it "puts the switch back when the save never reaches the server" do
      visit dev_settings_kit_page_path
      expect(page).to have_checked_field("kit_related_requests_switch")
      page.driver.browser.network_conditions = { offline: true, latency: 0, throughput: 0 }

      find("#kit_related_requests_switch").click
      expect(page).to have_css("#kit_related_requests_status .st-saved-failed", text: "Not saved. Check your connection and try again.")
      expect(page).to have_checked_field("kit_related_requests_switch")
    ensure
      page.driver.browser.delete_network_conditions
    end
  end

  describe "a task" do
    it "starts each step on its heading and a refused step on its message" do
      visit dev_settings_kit_task_path("name")
      expect(page).to have_css("h1.st-task-title:focus", text: "Name this key")

      click_button "Continue to review"
      expect(page).to have_css(".st-banner-danger:focus", text: "The key has no name yet")

      fill_in "Key name", with: "production-worker"
      click_button "Continue to review"
      expect(page).to have_css("h1.st-task-title:focus", text: "Create production-worker?")

      click_link "Back to Name it"
      expect(page).to have_field("Key name", with: "production-worker")
      click_button "Continue to review"
      click_button "Create key"
      expect(page).to have_css("h1.st-task-title:focus", text: "production-worker is ready")
    end

    # Turbo keeps a message that is still there, so nothing new appears.
    it "goes back to the message when the same step is refused again" do
      visit dev_settings_kit_task_path("name")
      2.times do
        find_button("Continue to review").send_keys(:enter)
        expect(page).to have_css(".st-banner-danger:focus", text: "The key has no name yet")
      end
    end

    it "asks before Exit leaves a step someone typed into" do
      visit dev_settings_kit_task_path("name")
      fill_in "Key name", with: "production-worker"
      click_link "Exit to Settings"

      expect(page).to have_css("dialog#settings_leave_dialog[open]")
      expect(page).to have_css("#settings_leave_dialog button:focus", text: "Keep editing")
      click_button "Leave without saving"
      expect(page).to have_current_path(dev_settings_kit_path)
      expect(severe_console_messages).to be_empty
    end
  end

  describe "layout" do
    it "puts the navigation beside the page and numbers a task's steps on a wide screen" do
      visit dev_settings_kit_page_path
      expect(page).to have_css("nav.st-nav a", text: "General")
      expect(page).to have_no_css("a.st-back")
      expect(page).to have_css(".st-frame-crumbs")
      expect(box("nav.st-nav")["right"]).to be <= box(".st-main")["left"]

      visit dev_settings_kit_task_path("name")
      expect(page).to have_css("ol.st-stepper li", count: 2)
      expect(page).to have_no_css(".st-progress")
      expect(page).to have_css(".st-task-crumbs")
      expect(page).to have_no_css(".st-task-bar-title")
    end

    it "makes the overview the navigation on a phone and gives pages a way back" do
      as_phone do
        visit dev_settings_kit_path
        expect(page).to have_css("h1", text: "Settings")
        expect(page).to have_no_css("nav.st-nav")
        expect(page).to have_no_css("a.st-back")
        expect(page).to have_css(".st-rows a.st-row-link", minimum: 6)
        expect(box(".st-row-link .st-row-value")["top"]).to be >= box(".st-row-link .st-row-title")["bottom"] - 1
        expect_page_to_fit_viewport

        first(".st-rows a.st-row-link", text: "General").click
        expect(page).to have_css("h1", text: "General")
        expect(page).to have_no_css("nav.st-nav")
        expect(page).to have_no_css(".st-frame-crumbs")
        expect(page).to have_css("a.st-back", text: "Settings")
        expect(box("a.st-back")["bottom"] - box("a.st-back")["top"]).to be >= 44
        expect_page_to_fit_viewport

        fill_in "Name", with: "Harbor API v2"
        expect(page).to have_css(".st-draft-bar")
        expect_page_to_fit_viewport

        click_link "Discard"
        find("a.st-back").click
        expect(page).to have_current_path(dev_settings_kit_path)
      end
    end

    it "turns a task's steps into a progress bar on a phone, with the named button first" do
      as_phone do
        visit dev_settings_kit_task_path("review", name: "production-worker")

        expect(page).to have_no_css("ol.st-stepper")
        expect(page).to have_no_css(".st-task-crumbs")
        expect(page).to have_css(".st-progress", text: "Step 2 of 2")
        expect(page).to have_css(".st-task-bar-title", text: "Create a key")
        expect(page).to have_link("Exit")
        expect(page).to have_no_css(".st-task-exit-to")

        primary = box(".st-task-footer .st-btn-primary")
        back = box(".st-task-footer .st-task-back")
        expect(primary["bottom"]).to be <= back["top"]
        expect(primary["width"]).to be_within(1).of(back["width"])
        expect(primary["width"]).to be >= 340
        expect(page).to have_css(".st-task-back", text: "Back to Name it")
        expect_page_to_fit_viewport
      end
    end

    it "puts the dialog at the bottom of a phone screen with the removal first" do
      as_phone do
        visit dev_settings_kit_page_path
        click_button "Remove"
        expect(page).to have_css("dialog#kit_remove_sam[open]")
        # The dialog slides up as it opens; measure it once it has settled.
        page.evaluate_async_script("Promise.all(document.getAnimations().map(animation => animation.finished.catch(() => {}))).then(arguments[0])")

        dialog = box("dialog#kit_remove_sam")
        viewport_height = page.evaluate_script("window.innerHeight")
        expect(viewport_height - dialog["bottom"]).to be_between(8, 24)
        expect(dialog["width"]).to be >= 350

        remove = box("#kit_remove_sam [data-dialog-target='confirm']")
        keep = box("#kit_remove_sam [data-dialog-target='cancel']")
        expect(remove["bottom"]).to be <= keep["top"]
        expect(remove["width"]).to be_within(1).of(keep["width"])
        expect(page).to have_css("#kit_remove_sam button:focus", text: "Keep Sam")
      end
    end
  end
end
