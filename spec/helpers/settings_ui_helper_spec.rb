# frozen_string_literal: true

require "rails_helper"
require "nokogiri"

RSpec.describe SettingsUiHelper, type: :helper do
  def html(markup)
    Nokogiri::HTML5.fragment(markup.to_s)
  end

  describe "#settings_field_error" do
    it "is an alert under its field that can take keyboard focus" do
      error = html(helper.settings_field_error("name_error", "Type a name. Nothing was saved.", focus: true)).at_css("span.st-field-error#name_error")

      expect(error.text).to eq("Type a name. Nothing was saved.")
      expect(error["role"]).to eq("alert")
      expect(error["tabindex"]).to eq("-1")
      expect(error["data-landing-target"]).to eq("message")
    end

    it "leaves focus alone unless asked, and renders nothing without a message" do
      expect(html(helper.settings_field_error("name_error", "Type a name.")).at_css("span")["data-landing-target"]).to be_nil
      expect(helper.settings_field_error("name_error", nil)).to be_nil
    end
  end

  describe "#settings_frame" do
    it "draws one centred column, with no navigation or trail, for an area that is one page" do
      page = html(helper.settings_frame(title: "My account", lead: "You sign in as dana@example.com.") { helper.tag.p("Rows") })

      expect(page.at_css(".st-frame.st-frame-single h1.st-page-title").text).to eq("My account")
      expect(page.at_css(".st-main p.st-lead").text).to eq("You sign in as dana@example.com.")
      expect(page.css("nav, a.st-back")).to be_empty
      expect(page.text).to include("Rows")
    end

    it "keeps the navigation beside the page for an area with several pages" do
      navigation = SettingsNavigation.new(label: "Settings", overview_path: "/s", current: :general,
                                          groups: [ SettingsNavigation.group("Project", SettingsNavigation.item(:general, "General", "/s/general")) ])
      page = html(helper.settings_frame(navigation: navigation, title: "General") { "" })

      expect(page.at_css("nav.st-nav a[aria-current='page']").text.strip).to eq("General")
      expect(page.at_css(".st-frame-single")).to be_nil
      expect(page.at_css("a.st-back")["href"]).to eq("/s")
    end
  end

  describe "#settings_row" do
    it "links a row that opens a page and gives it a chevron" do
      row = html(helper.settings_row("People", value: "3 people", href: "/settings/people", icon: :team))
      link = row.at_css("li.st-row-item > a.st-row.st-row-link")

      expect(link["href"]).to eq("/settings/people")
      expect(link.at_css(".st-row-title").text).to eq("People")
      expect(link.at_css(".st-row-value").text).to eq("3 people")
      expect(link.at_css("svg.st-row-chevron")).to be_present
      expect(link.at_css(".st-row-icon svg")).to be_present
      expect(link.css("div")).to be_empty
    end

    it "shows a plain row without a link, a chevron or a place for Saved" do
      row = html(helper.settings_row("Slug", value: "harbor-api", mono: true))

      expect(row.at_css("a")).to be_nil
      expect(row.at_css(".st-row-chevron")).to be_nil
      expect(row.at_css(".st-saved")).to be_nil
      expect(row.at_css(".st-row-value.st-row-value-mono").text).to eq("harbor-api")
    end

    it "gives a row with a control a place where Saved appears" do
      row = html(helper.settings_row("Find related requests", sub: "Links an error to its requests.", id: "related") { helper.tag.button("Flip") })

      expect(row.at_css("li#related")).to be_present
      expect(row.at_css("#related_title").text).to eq("Find related requests")
      expect(row.at_css(".st-row-sub-text").text).to eq("Links an error to its requests.")
      status = row.at_css("span.st-saved#related_status")
      expect(status["role"]).to eq("status")
      expect(status.text).to eq("")
      expect(row.at_css("div.st-row-control button").text).to eq("Flip")
    end

    it "never gives a row that links a place for Saved" do
      row = html(helper.settings_row("People", href: "/settings/people", id: "people"))

      expect(row.at_css(".st-saved")).to be_nil
    end

    it "marks a danger row" do
      row = html(helper.settings_row("Delete project", danger: true))

      expect(row.at_css(".st-row.st-row-danger .st-row-title").text).to eq("Delete project")
    end

    it "tags a value the environment controls" do
      row = html(helper.settings_row("SMTP server", value: "smtp.example.com", locked: true))
      lock = row.at_css(".st-row-control .st-lock")

      expect(lock.text).to eq("Environment controls this setting")
      expect(lock.at_css("svg")["aria-hidden"]).to eq("true")
      expect(html(helper.settings_row("Plan", locked: "Set by your host")).at_css(".st-lock").text).to start_with("Set by your host")
    end

    it "shows initials for a person and hides them from screen readers" do
      avatar = html(helper.settings_row("sam@example.com", avatar: "SR")).at_css(".st-row-avatar")

      expect(avatar.text).to eq("SR")
      expect(avatar["aria-hidden"]).to eq("true")
    end
  end

  describe "#settings_group" do
    it "titles a list of rows and puts the note under it" do
      group = html(helper.settings_group("Project", note: "Only the owner sees this group.", id: "project") { helper.settings_row("General", href: "/g") })

      expect(group.at_css("section.st-group#project h2.st-group-title").text).to eq("Project")
      expect(group.at_css("ul.st-rows")["role"]).to eq("list")
      expect(group.css("ul.st-rows > li.st-row-item").size).to eq(1)
      expect(group.at_css(".st-group-note").text).to eq("Only the owner sees this group.")
    end

    it "leaves the heading out when the group has no title" do
      group = html(helper.settings_group { helper.settings_row("Key name", value: "ci") })

      expect(group.at_css(".st-group-header")).to be_nil
      expect(group.at_css(".st-group-note")).to be_nil
    end
  end

  describe "save at once" do
    it "confirms in the row with a Turbo Stream" do
      stream = html(helper.settings_saved_stream("related"))
      update = stream.at_css("turbo-stream")

      expect(update["action"]).to eq("update")
      expect(update["target"]).to eq("related_status")
      message = Nokogiri::HTML5.fragment(update.at_css("template").inner_html).at_css(".st-saved-message.st-saved-ok")
      expect(message.text.strip).to eq("Saved")
      expect(message.has_attribute?("data-turbo-temporary")).to be(true)
    end

    it "says what was not saved in the same place" do
      stream = html(helper.settings_not_saved_stream("related", "Not saved. Choose Member or Admin."))
      message = Nokogiri::HTML5.fragment(stream.at_css("turbo-stream[target='related_status'] template").inner_html)

      expect(message.at_css(".st-saved-message.st-saved-failed").text.strip).to eq("Not saved. Choose Member or Admin.")
    end

    it "builds a switch that posts its own change" do
      form = html(helper.settings_switch(url: "/settings/related", name: "project[related]", checked: true, row: "related")).at_css("form.st-autosave")
      switch = form.at_css("input.st-switch")

      expect(form["action"]).to eq("/settings/related")
      expect(form.at_css("input[name='_method']")["value"]).to eq("patch")
      expect(form["data-controller"]).to eq("autosave")
      expect(form["data-action"]).to include("change->autosave#save", "turbo:submit-end->autosave#finish")
      expect(form["data-autosave-status-value"]).to eq("related_status")
      expect(switch["type"]).to eq("checkbox")
      expect(switch["role"]).to eq("switch")
      expect(switch["id"]).to eq("related_switch")
      expect(switch["aria-labelledby"]).to eq("related_title")
      expect(switch.has_attribute?("checked")).to be(true)
      expect(switch["value"]).to eq("1")
      expect(form.at_css("input[type='hidden'][name='project[related]']")["value"]).to eq("0")
      expect(form.at_css("template[data-autosave-target='failure']")).to be_present
      expect(form.at_css("noscript")).to be_present
    end

    it "builds a list choice that posts its own change" do
      form = html(helper.settings_choice(url: "/members/1", name: "membership[role]", options: [ %w[Member member], %w[Admin admin] ],
                                         selected: "admin", row: "member_1", label: "Role for sam@example.com")).at_css("form.st-autosave")
      select = form.at_css("select.st-select#member_1_choice")

      expect(select["name"]).to eq("membership[role]")
      expect(select["aria-label"]).to eq("Role for sam@example.com")
      expect(select["data-autosave-target"]).to eq("control")
      expect(select.at_css("option[selected]")["value"]).to eq("admin")
      expect(form["data-autosave-status-value"]).to eq("member_1_status")
    end
  end

  describe "the side navigation" do
    it "puts a dot on a page that needs a look, and says so" do
      calm = html(helper.settings_nav_link(SettingsNavigation.item(:email, "Email", "/email", icon: :mail), current: false))
      marked = html(helper.settings_nav_link(SettingsNavigation.item(:jobs, "Background jobs", "/jobs", icon: :setup, attention: true), current: false))

      expect(calm.at_css(".st-nav-attention")).to be_nil
      expect(marked.at_css(".st-nav-attention").text).to eq(", needs a look")
      expect(marked.at_css(".st-nav-label").text).to eq("Background jobs")
    end
  end

  describe "drafts" do
    it "wires a form as a draft" do
      data = helper.settings_draft_data

      expect(data[:controller]).to eq("draft")
      expect(data[:action]).to include("input->draft#changed", "turbo:before-visit@document->draft#leaving", "beforeunload@window->draft#unloading")
      expect(data[:draft_dirty_value]).to be(false)
      expect(helper.settings_draft_data(dirty: true)[:draft_dirty_value]).to be(true)
      expect(data).not_to have_key(:draft_within_value)
      expect(helper.settings_draft_data(dirty: true, within: "/task")[:draft_within_value]).to eq("/task")
    end

    it "keeps the bar out of sight until something changes" do
      bar = html(helper.settings_draft_bar(discard_path: "/settings/general")).at_css(".st-draft-bar")

      expect(bar.has_attribute?("hidden")).to be(true)
      expect(bar.at_css("strong").text).to eq("Unsaved changes")
      expect(bar.at_css("a.st-draft-discard")["href"]).to eq("/settings/general")
      expect(bar.at_css("a.st-draft-discard")["data-action"]).to eq("draft#discard")
      expect(bar.at_css("button.st-draft-save[type='submit']").text).to eq("Save changes")
    end

    it "shows the bar from the start after a refused save" do
      bar = html(helper.settings_draft_bar(discard_path: "/settings/general", dirty: true, save: "Save name")).at_css(".st-draft-bar")

      expect(bar.has_attribute?("hidden")).to be(false)
      expect(bar.at_css(".st-draft-summary").text).to eq("These changes are not saved yet.")
      expect(bar.at_css("button.st-draft-save").text).to eq("Save name")
    end

    it "asks before leaving through a dialog the draft owns" do
      dialog = html(helper.settings_leave_dialog).at_css("dialog#settings_leave_dialog")

      expect(dialog["data-draft-target"]).to eq("leaveDialog")
      expect(dialog.at_css("h2").text).to eq("Leave without saving?")
      expect(dialog.css("button").map(&:text)).to eq([ "Keep editing", "Leave without saving" ])
    end
  end

  describe "#settings_dialog" do
    let(:dialog) do
      html(helper.settings_dialog(
        id: "remove_sam", title: "Remove sam@example.com from Harbor API?", confirm: "Remove Sam", cancel: "Keep Sam",
        facts: { stops: "Sam can no longer open Harbor API.", changes: "Their 4 open issues go back to unassigned.", stays: "Sam's account." }
      )).at_css("dialog")
    end

    it "is a labelled modal dialog that holds no form" do
      expect(dialog["id"]).to eq("remove_sam")
      expect(dialog["aria-labelledby"]).to eq("remove_sam_title")
      expect(dialog.at_css("h2#remove_sam_title").text).to eq("Remove sam@example.com from Harbor API?")
      expect(dialog["data-controller"]).to eq("dialog")
      expect(dialog["data-action"]).to include("close->dialog#closed", "click->dialog#backdrop")
      expect(dialog.at_css("form")).to be_nil
      expect(dialog.has_attribute?("open")).to be(false)
    end

    it "lists what stops, what changes and what stays" do
      facts = dialog.css("dl.st-facts > div.st-fact").map { |fact| [ fact.at_css("dt").text, fact.at_css("dd").text ] }

      expect(facts).to eq([
        [ "Stops", "Sam can no longer open Harbor API." ],
        [ "Changes", "Their 4 open issues go back to unassigned." ],
        [ "Stays", "Sam's account." ]
      ])
      expect(dialog.at_css(".st-fact.st-fact-stops")).to be_present
    end

    it "has two named buttons and starts on the one that keeps things" do
      cancel, confirm = dialog.css(".st-dialog-actions button")

      expect(cancel.text).to eq("Keep Sam")
      expect(cancel.has_attribute?("autofocus")).to be(true)
      expect(cancel["type"]).to eq("button")
      expect(confirm.text).to eq("Remove Sam")
      expect(confirm["class"]).to include("st-btn-danger")
      expect(confirm.has_attribute?("disabled")).to be(false)
    end

    it "locks the confirm button behind a typed phrase that is never sent" do
      typed = html(helper.settings_dialog(id: "delete_project", title: "Delete Harbor API?", confirm: "Delete project", cancel: "Keep project", phrase: "harbor-api")).at_css("dialog")
      input = typed.at_css("input#delete_project_phrase")

      expect(typed["data-dialog-phrase-value"]).to eq("harbor-api")
      expect(typed.at_css("label[for='delete_project_phrase']").text).to eq("Type harbor-api to confirm")
      expect(input.has_attribute?("name")).to be(false)
      expect(typed.css(".st-dialog-actions button").last.has_attribute?("disabled")).to be(true)
      expect(typed.css(".st-dialog-actions button").first.has_attribute?("autofocus")).to be(false)
    end

    it "takes the place of turbo_confirm on a form" do
      expect(helper.settings_confirm_data("remove_sam", "Remove Sam?")).to eq(turbo_confirm: "Remove Sam?", confirm_dialog: "remove_sam")
    end
  end

  describe "#settings_banner" do
    it "says what changed and what happens next, politely" do
      banner = html(helper.settings_banner("Sam no longer has access", "Their 4 open issues went back to unassigned.")).at_css(".st-banner")

      expect(banner["class"]).to include("st-banner-success")
      expect(banner["role"]).to eq("status")
      expect(banner.at_css("strong").text).to eq("Sam no longer has access")
      expect(banner.at_css(".st-banner-text span").text).to eq("Their 4 open issues went back to unassigned.")
      expect(banner.has_attribute?("tabindex")).to be(false)
    end

    it "is an alert that takes focus when something was refused" do
      banner = html(helper.settings_banner("The name was not saved", "Type a name, then save again.", tone: :danger, focus: true)).at_css(".st-banner")

      expect(banner["role"]).to eq("alert")
      expect(banner["tabindex"]).to eq("-1")
      expect(banner["data-landing-target"]).to eq("message")
    end

    it "carries the button that fixes it" do
      banner = html(helper.settings_banner("GitHub is not connected", tone: :warning) { helper.link_to("Connect GitHub", "/connect") })

      expect(banner.at_css(".st-banner-action a")["href"]).to eq("/connect")
    end
  end

  describe "tasks" do
    let(:frame) do
      TaskFrame.new(title: "Connect GitHub", exit_to: "Source code", exit_path: "/source", current: :repositories,
                    steps: [ TaskFrame.step(:account, "Choose account"), TaskFrame.step(:repositories, "Pick repositories"), TaskFrame.step(:review, "Review") ])
    end

    it "numbers the steps and marks where the task stands" do
      steps = html(helper.settings_stepper(frame)).css("ol.st-stepper > li.st-step")

      expect(steps.map { |step| step["class"] }).to eq([ "st-step st-step-done", "st-step st-step-current", "st-step st-step-upcoming" ])
      expect(steps[0].at_css(".st-step-label").text.squish).to eq("Done: Choose account")
      expect(steps[0].at_css(".st-step-marker svg")).to be_present
      expect(steps[1]["aria-current"]).to eq("step")
      expect(steps[1].at_css(".st-step-marker").text.strip).to eq("2")
      expect(steps[2].has_attribute?("aria-current")).to be(false)
    end

    it "carries the same place as a progress bar for a phone" do
      progress = html(helper.settings_stepper(frame)).at_css(".st-progress")
      bar = progress.at_css("[role='progressbar']")

      expect(progress.at_css(".st-progress-text").text.squish).to eq("Step 2 of 3 Pick repositories")
      expect(bar["aria-valuenow"]).to eq("2")
      expect(bar["aria-valuemax"]).to eq("3")
      expect(bar["aria-valuetext"]).to eq("Step 2 of 3")
      expect(bar.at_css("div")["style"]).to include("width: 67%")
    end

    it "opens a step on a heading that can take focus" do
      step = html(helper.settings_task_step(title: "Pick repositories", lead: "Choose what Harbor API runs.", aside: [ [ "Why", "So errors link to code." ] ]) { "fields" })
      heading = step.at_css("section.st-task-card h1.st-task-title")

      expect(step.at_css("section.st-task-card")["data-controller"]).to eq("landing")
      expect(heading["tabindex"]).to eq("-1")
      expect(heading["data-landing-target"]).to eq("heading")
      expect(step.at_css("section.st-task-card")["aria-labelledby"]).to eq(heading["id"])
      expect(step.at_css(".st-task-aside p strong").text).to eq("Why")
      expect(step.at_css("section.st-task-card").text).to include("fields")
    end

    it "ends a step with Back, Cancel and one named primary button" do
      footer = html(helper.settings_task_footer(primary: "Connect 2 repositories", back: [ "Choose account", "/task/account" ],
                                                cancel: [ "Cancel", "/source" ], hint: "Nothing is connected yet.")).at_css(".st-task-footer")

      back = footer.at_css("a.st-task-back")
      expect(back["href"]).to eq("/task/account")
      expect(back.text.squish).to eq("Back to Choose account")
      expect(footer.at_css("a.st-task-cancel")["href"]).to eq("/source")
      expect(footer.at_css(".st-task-hint").text).to eq("Nothing is connected yet.")
      expect(footer.css("button").map { |button| [ button["type"], button.text ] }).to eq([ [ "submit", "Connect 2 repositories" ] ])
      expect(footer.css(".st-btn-primary").size).to eq(1)
    end

    it "leaves Back and Cancel out when a step has neither" do
      footer = html(helper.settings_task_footer(primary: "Create key")).at_css(".st-task-footer")

      expect(footer.css("a")).to be_empty
    end

    it "finishes with what changed, what happens next and one main way on" do
      finish = html(helper.settings_finish(title: "GitHub is connected", lead: "2 repositories.",
                                           changed: [ "Harbor API is linked to 2 repositories." ],
                                           next_steps: [ "New errors link to the code.", "Deploys show on the timeline." ],
                                           primary: [ "Back to Source code", "/source" ], secondary: [ "Open an error", "/errors" ])).at_css(".st-finish")

      expect(finish.at_css("h1.st-finish-title").text).to eq("GitHub is connected")
      expect(finish.at_css("h1")["data-landing-target"]).to eq("heading")
      lists = finish.css(".st-finish-list").to_h { |list| [ list.at_css("h2").text, list.css("li").map(&:text) ] }
      expect(lists).to eq(
        "What changed" => [ "Harbor API is linked to 2 repositories." ],
        "What happens next" => [ "New errors link to the code.", "Deploys show on the timeline." ]
      )
      expect(finish.css(".st-finish-actions a").map { |link| [ link.text, link["href"], link["class"] ] }).to eq([
        [ "Back to Source code", "/source", "st-btn st-btn-primary" ],
        [ "Open an error", "/errors", "st-btn st-btn-secondary" ]
      ])
    end
  end

  describe "#settings_pill and #settings_next_step" do
    it "labels a status in words, with the dot as decoration" do
      pill = html(helper.settings_pill("Not connected", tone: :warning)).at_css(".st-pill.st-pill-warning")

      expect(pill.text).to eq("Not connected")
      expect(pill.at_css(".st-pill-dot")["aria-hidden"]).to eq("true")
    end

    it "shows one recommended step with its button" do
      step = html(helper.settings_next_step(title: "Create your first key", text: "It takes a minute.") { helper.link_to("Create a key", "/keys/new") })

      expect(step.at_css(".st-next-kicker").text).to eq("Next step")
      expect(step.at_css(".st-next-title").text).to eq("Create your first key")
      expect(step.at_css(".st-next-action a")["href"]).to eq("/keys/new")
    end
  end
end
