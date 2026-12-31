# frozen_string_literal: true

require "rails_helper"
require "nokogiri"

# The sample screens are where the shared settings pieces are put together the
# way a real settings area will use them, so these requests cover how the pieces
# answer: the frame around a page, the task layout, "Saved" in a row, a refused
# save, and the banner a finished one-step task leaves behind.
RSpec.describe "Settings pieces sample screens", type: :request do
  def page
    Nokogiri::HTML5(response.body)
  end

  def stream_message(target)
    template = Nokogiri::HTML5.fragment(response.body).at_css("turbo-stream[action='update'][target='#{target}'] template")
    Nokogiri::HTML5.fragment(template.inner_html).at_css(".st-saved-message")
  end

  describe "signed out" do
    it "sends every sample screen to sign in" do
      requests = {
        "overview" => -> { get dev_settings_kit_path },
        "page" => -> { get dev_settings_kit_page_path },
        "save draft" => -> { patch dev_settings_kit_draft_path, params: { draft: { name: "Nope" } } },
        "save setting" => -> { patch dev_settings_kit_setting_path, params: { setting: { role: "admin" } } },
        "removal" => -> { delete dev_settings_kit_removal_path },
        "task step" => -> { get dev_settings_kit_task_path("name") },
        "advance task" => -> { post dev_settings_kit_task_path("name"), params: { name: "ci" } },
        "finish" => -> { get dev_settings_kit_finish_path }
      }

      unprotected = requests.reject do |_label, request|
        request.call
        response.redirect? && response.location.end_with?(new_user_session_path)
      end

      expect(unprotected.keys).to be_empty
    end
  end

  it "is routed in development and test only" do
    allow(Rails).to receive(:env).and_return(ActiveSupport::EnvironmentInquirer.new("production"))
    Rails.application.reload_routes!
    paths = Rails.application.routes.routes.map { |route| route.path.spec.to_s }

    expect(paths.grep(/settings-kit/)).to be_empty
  ensure
    RSpec::Mocks.space.proxy_for(Rails).reset
    Rails.application.reload_routes!
    expect(Rails.application.routes.routes.map { |route| route.path.spec.to_s }.grep(/settings-kit/)).not_to be_empty
  end

  describe "signed in" do
    before { sign_in users(:one) }

    describe "the frame" do
      it "draws the overview with the navigation and no trail" do
        get dev_settings_kit_path

        expect(response).to have_http_status(:ok)
        nav = page.at_css("nav.st-nav[aria-label='Sample settings']")
        expect(nav.css("a.st-nav-link").map { |link| link.text.strip }).to eq([ "Overview", "General", "API keys", "My notifications" ])
        expect(nav.css("a[aria-current='page']").map { |link| link.text.strip }).to eq([ "Overview" ])
        expect(nav.css(".st-nav-heading").map(&:text)).to eq([ "Project", "Only you" ])
        expect(page.at_css("h1.st-page-title").text).to eq("Settings")
        expect(page.at_css(".st-back")).to be_nil
        expect(page.at_css(".st-frame-crumbs")).to be_nil
        expect(page.css("section.st-next .st-btn-primary").size).to eq(1)
        expect(page.css(".st-rows a.st-row-link").size).to eq(6)
      end

      it "draws a page inside the app's own layout with a way back" do
        get dev_settings_kit_page_path

        expect(response).to have_http_status(:ok)
        expect(page.at_css("nav.st-nav a[aria-current='page']").text.strip).to eq("General")
        back = page.at_css("a.st-back")
        expect(back["href"]).to eq(dev_settings_kit_path)
        expect(back.text.squish).to eq("Back to Settings")
        crumbs = page.css(".st-frame-crumbs li")
        expect(crumbs.map { |crumb| crumb.text.strip }).to eq(%w[Settings General])
        expect(page.at_css(".st-frame-crumbs [aria-current='page']").text).to eq("General")
        expect(crumbs.first.at_css("a")["href"]).to eq(dev_settings_kit_path)
        expect(page.at_css("body")["class"].to_s).not_to include("st-task-body")
        expect(page.at_css(".st-task-bar")).to be_nil
      end

      it "starts a draft clean, with its bar hidden and its leave dialog closed" do
        get dev_settings_kit_page_path

        form = page.at_css("form[data-controller='draft']")
        expect(form["data-draft-dirty-value"]).to eq("false")
        expect(form.at_css(".st-draft-bar").has_attribute?("hidden")).to be(true)
        expect(form.at_css("dialog[data-draft-target='leaveDialog']").has_attribute?("open")).to be(false)
        expect(page.at_css(".st-banner-danger")).to be_nil
      end

      it "sends a removal through its dialog in place of turbo_confirm alone" do
        get dev_settings_kit_page_path

        form = page.at_css("form[action='#{dev_settings_kit_removal_path}'][data-confirm-dialog='kit_remove_sam']")
        expect(form["data-turbo-confirm"]).to eq("Remove sam@example.com from Harbor API?")
        expect(page.at_css("dialog#kit_remove_sam h2").text).to eq(form["data-turbo-confirm"])
        expect(page.at_css("dialog#kit_delete_project")["data-dialog-phrase-value"]).to eq("harbor-api")
      end
    end

    describe "saving a draft" do
      it "saves, then says so once in one banner on the page it returns to" do
        patch dev_settings_kit_draft_path, params: { draft: { name: "Harbor", description: "Public API." } }

        expect(response).to redirect_to(dev_settings_kit_page_path)
        expect(response).to have_http_status(:see_other)

        follow_redirect!
        banner = page.at_css(".st-banner.st-banner-success")
        expect(banner.at_css("strong").text).to eq("Harbor is saved")
        expect(banner["role"]).to eq("status")
        expect(banner["data-landing-target"]).to eq("message")
        expect(page.at_css("input[name='draft[name]']")["value"]).to eq("Harbor")
        expect(page.css(".st-banner-success").size).to eq(1)

        get dev_settings_kit_page_path
        expect(page.at_css(".st-banner-success")).to be_nil
      end

      it "refuses a blank name and keeps what was typed as an unsaved draft" do
        patch dev_settings_kit_draft_path, params: { draft: { name: "", description: "Typed and not lost." } }

        expect(response).to have_http_status(:unprocessable_content)
        alert = page.at_css(".st-banner.st-banner-danger[role='alert']")
        expect(alert.at_css("strong").text).to eq("The name was not saved")
        expect(alert["data-landing-target"]).to eq("message")
        form = page.at_css("form[data-controller='draft']")
        expect(form["data-draft-dirty-value"]).to eq("true")
        expect(form.at_css(".st-draft-bar").has_attribute?("hidden")).to be(false)
        expect(form.at_css("textarea[name='draft[description]']").text.strip).to eq("Typed and not lost.")

        get dev_settings_kit_page_path
        expect(page.at_css("textarea[name='draft[description]']").text).not_to include("Typed and not lost.")
      end
    end

    describe "saving at once" do
      it "confirms a switch in its own row" do
        patch dev_settings_kit_setting_path, params: { setting: { related_requests: "0" } }, as: :turbo_stream

        expect(response).to have_http_status(:ok)
        expect(response.media_type).to eq("text/vnd.turbo-stream.html")
        expect(stream_message("kit_related_requests_status")["class"]).to include("st-saved-ok")
        expect(stream_message("kit_related_requests_status").text.strip).to eq("Saved")

        get dev_settings_kit_page_path
        expect(page.at_css("#kit_related_requests_switch").has_attribute?("checked")).to be(false)
      end

      it "confirms a list choice with what it now means" do
        patch dev_settings_kit_setting_path, params: { setting: { role: "admin" } }, as: :turbo_stream

        expect(stream_message("kit_member_sam_status").text.strip).to eq("Saved. Sam can now manage keys and people")

        get dev_settings_kit_page_path
        expect(page.at_css("#kit_member_sam_choice option[selected]")["value"]).to eq("admin")
      end

      it "refuses a choice in the same row and saves nothing" do
        patch dev_settings_kit_setting_path, params: { setting: { role: "owner" } }, as: :turbo_stream

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.media_type).to eq("text/vnd.turbo-stream.html")
        expect(stream_message("kit_member_sam_status")["class"]).to include("st-saved-failed")
        expect(stream_message("kit_member_sam_status").text.strip).to start_with("Not saved.")

        get dev_settings_kit_page_path
        expect(page.at_css("#kit_member_sam_choice option[selected]")["value"]).to eq("member")
      end

      it "goes back to the page when the browser sent a plain form" do
        patch dev_settings_kit_setting_path, params: { setting: { related_requests: "0" } }

        expect(response).to redirect_to(dev_settings_kit_page_path)
        expect(response).to have_http_status(:see_other)
      end
    end

    describe "a removal" do
      it "returns to the page with one sentence of what changed" do
        delete dev_settings_kit_removal_path

        expect(response).to redirect_to(dev_settings_kit_page_path)
        follow_redirect!
        banner = page.at_css(".st-banner-success")
        expect(banner.at_css("strong").text).to eq("Sam no longer has access to Harbor API")
        expect(banner.at_css(".st-banner-text span").text).to eq("Their 4 open issues went back to unassigned.")
      end
    end

    describe "the task layout" do
      it "takes the whole screen: Exit, the trail and the steps, and no app navigation" do
        get dev_settings_kit_task_path("name")

        expect(response).to have_http_status(:ok)
        expect(page.at_css("body.st-task-body")).to be_present
        expect(page.at_css("nav.st-nav")).to be_nil
        expect(page.at_css("[data-controller~='nav']")).to be_nil
        exit_link = page.at_css("header.st-task-bar a.st-task-exit")
        expect(exit_link["href"]).to eq(dev_settings_kit_path)
        expect(exit_link.text.squish).to eq("Exit to Settings")
        expect(page.css(".st-task-crumbs li").map { |crumb| crumb.text.strip }).to eq([ "Harbor API", "Settings", "Create a key" ])
        expect(page.at_css(".st-task-bar-title").text).to eq("Create a key")
        expect(page.css("ol.st-stepper li").map { |step| step["class"] }).to eq([ "st-step st-step-current", "st-step st-step-upcoming" ])
        expect(page.at_css("[role='progressbar']")["aria-valuetext"]).to eq("Step 1 of 2")
        expect(page.at_css("h1.st-task-title").text).to eq("Name this key")
        expect(page.css(".st-task-footer .st-btn-primary").map(&:text)).to eq([ "Continue to review" ])
        expect(page.at_css(".st-task-footer a.st-task-back")).to be_nil
      end

      it "refuses a step in place and points at what to do" do
        post dev_settings_kit_task_path("name"), params: { name: " " }

        expect(response).to have_http_status(:unprocessable_content)
        alert = page.at_css(".st-task-card .st-banner-danger[role='alert']")
        expect(alert.at_css("strong").text).to eq("The key has no name yet")
        expect(alert["tabindex"]).to eq("-1")
        expect(page.at_css("ol.st-stepper li[aria-current='step']").text).to include("Name it")
      end

      it "moves to the next step, which names the step Back returns to" do
        post dev_settings_kit_task_path("name"), params: { name: "production-worker" }

        expect(response).to redirect_to(dev_settings_kit_task_path("review", name: "production-worker"))
        follow_redirect!
        expect(page.css("ol.st-stepper li").map { |step| step["class"] }).to eq([ "st-step st-step-done", "st-step st-step-current" ])
        back = page.at_css(".st-task-footer a.st-task-back")
        expect(back.text.squish).to eq("Back to Name it")
        expect(back["href"]).to eq(dev_settings_kit_task_path("name", name: "production-worker"))
        expect(page.css(".st-task-footer button[type='submit']").map(&:text)).to eq([ "Create key" ])
      end

      it "ends on a finish screen with every step done" do
        post dev_settings_kit_task_path("review"), params: { name: "production-worker" }

        expect(response).to redirect_to(dev_settings_kit_finish_path(name: "production-worker"))
        follow_redirect!
        expect(page.css("ol.st-stepper li").map { |step| step["class"] }.uniq).to eq([ "st-step st-step-done" ])
        expect(page.at_css("[role='progressbar']")["aria-valuetext"]).to eq("All 2 steps done")
        expect(page.at_css(".st-finish h1").text).to eq("production-worker is ready")
        expect(page.css(".st-finish-list h2").map(&:text)).to eq([ "What changed", "What happens next" ])
        expect(page.css(".st-finish-actions a").map(&:text)).to eq([ "Back to Settings", "Create another key" ])
      end

      it "opens the first step for a step it does not know" do
        get dev_settings_kit_task_path("nonsense")

        expect(response).to have_http_status(:ok)
        expect(page.at_css("h1.st-task-title").text).to eq("Name this key")
      end
    end
  end
end
