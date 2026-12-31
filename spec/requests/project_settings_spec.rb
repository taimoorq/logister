# frozen_string_literal: true

require "rails_helper"
require "nokogiri"

RSpec.describe "Project settings", type: :request do
  let(:owner) { create(:user) }
  let(:project) { create(:project, user: owner, name: "Harbor API") }

  def document
    Nokogiri::HTML.parse(response.body)
  end

  def settings_navigation
    document.at_css("nav[aria-label='Project settings']")
  end

  def row(title)
    document.css(".st-row-item").find { |item| item.at_css(".st-row-title")&.text&.strip == title }
  end

  def with_instance_admin(user)
    original = ENV["LOGISTER_ADMIN_EMAILS"]
    ENV["LOGISTER_ADMIN_EMAILS"] = user.email
    yield
  ensure
    ENV["LOGISTER_ADMIN_EMAILS"] = original
  end

  # What each role can open. routes_protection_spec covers signed-out visitors
  # and people who cannot open the project at all.
  describe "the pages" do
    let(:ios_app) { create(:project, :ios, user: owner, name: "Harbor iOS") }

    everyone = {
      "Settings" => :settings_project_path,
      "General" => :settings_general_project_path,
      "My notifications" => :settings_notifications_project_path
    }
    managers = {
      "People" => :settings_people_project_path,
      "Invite someone to Harbor iOS" => :settings_people_invite_project_path,
      "API keys" => :settings_keys_project_path,
      "Name this key" => :settings_keys_new_project_path,
      "Revoked keys" => :settings_keys_revoked_project_path,
      "Source code" => :settings_source_project_path,
      "App Store" => :settings_store_project_path,
      "Linked projects" => :settings_links_project_path,
      "Storage & retention" => :settings_data_project_path
    }
    owners = { "Delete Harbor iOS" => :settings_general_delete_project_path }
    instance_admins = { "Rate limits" => :settings_limits_project_path }
    all = everyone.merge(managers, owners, instance_admins)

    def opened_pages(pages, user)
      pages.select do |title, route|
        sign_in user # a 404 raised inside a request does not keep the session
        get public_send(route, ios_app)
        response.successful? && document.at_css("h1").text.strip == title
      end.keys
    end

    it "opens a member's own pages and nothing that manages the project" do
      member = create(:user)
      create(:project_membership, project: ios_app, user: member, role: :viewer)

      expect(opened_pages(all, member)).to eq(everyone.keys)
    end

    it "opens the managing pages for a project admin, but not deletion" do
      admin = create(:user)
      create(:project_membership, project: ios_app, user: admin, role: :admin)

      expect(opened_pages(all, admin)).to eq(everyone.keys + managers.keys)
    end

    it "opens everything but the instance admins' page for the owner" do
      expect(opened_pages(all, owner)).to eq(everyone.keys + managers.keys + owners.keys)
    end

    it "opens rate limits for an instance admin on a project they do not belong to" do
      operator = create(:user)
      with_instance_admin(operator) do
        expect(opened_pages(all, operator)).to eq(everyone.keys + instance_admins.keys)
      end
    end

    it "answers not found for a store page the project type does not have" do
      sign_in owner
      get settings_store_project_path(project)

      expect(response).to have_http_status(:not_found)
    end

    it "names the store page after the project type's store" do
      { android: "Google Play", ios: "App Store", cloudflare_pages: "Cloudflare Pages" }.each do |trait, title|
        sign_in owner
        get settings_store_project_path(create(:project, trait, user: owner))

        expect(document.at_css("h1").text.strip).to eq(title)
      end
    end

    it "names the page and the project in the browser tab, with special characters as typed" do
      ios_app.update!(name: "Dana's R&D iOS")
      sign_in ios_app.user

      get settings_data_project_path(ios_app)

      expect(document.at_css("title").text).to eq("Storage & retention · Dana's R&D iOS | Logister")
    end

    it "groups the navigation, marks the current page and keeps the Settings tab current" do
      sign_in owner
      get settings_people_project_path(project)

      expect(settings_navigation.css("a").map { |link| link.text.strip })
        .to eq([ "Overview", "General", "People", "API keys", "Source code", "Linked projects", "Storage & retention", "My notifications" ])
      expect(settings_navigation.at_css("a[aria-current='page']")["href"]).to eq(settings_people_project_path(project))
      tabs = document.at_css("nav[aria-label='Project sections']")
      expect(tabs.css("a").last["class"]).to include("project-tab-pinned")
      expect(tabs.at_css("a[aria-current='page']")["href"]).to eq(settings_project_path(project))
      expect(document.css("h1").size).to eq(1)
    end
  end

  describe "the old addresses" do
    before { sign_in owner }

    {
      "general" => :settings_general_project_path,
      "danger" => :settings_general_project_path,
      "team" => :settings_people_project_path,
      "integrations" => :settings_source_project_path,
      "connections" => :settings_links_project_path,
      "data" => :settings_data_project_path,
      "notifications" => :settings_notifications_project_path,
      "admin" => :settings_general_project_path,
      "unknown" => :settings_general_project_path,
      "" => :settings_general_project_path
    }.each do |section, route|
      it "sends ?section=#{section} to its page" do
        get settings_project_path(project, section: section)

        expect(response).to redirect_to(public_send(route, project))
      end
    end

    it "sends an instance admin's ?section=admin to rate limits" do
      with_instance_admin(owner) do
        get settings_project_path(project, section: "admin")
        expect(response).to redirect_to(settings_limits_project_path(project))
      end
    end

    it "sends a member who may not open the page to General" do
      member = create(:user)
      create(:project_membership, project: project, user: member)
      sign_in member

      get settings_project_path(project, section: "team")
      expect(response).to redirect_to(settings_general_project_path(project))
    end

    it "keeps the rest of the query, as text that cannot change where it goes" do
      get settings_project_path(project, section: "notifications", notification_path: "health")
      expect(response).to redirect_to(settings_notifications_project_path(project, notification_path: "health"))

      get "#{settings_project_path(project)}?section=data&script_name=//evil.example&host=evil.example&anchor=x"
      expect(URI(response.location)).to have_attributes(host: "www.example.com", path: settings_data_project_path(project))
    end

    it "moves the linked projects page with its query" do
      get "/projects/#{project.uuid}/project_links?direction=outgoing"

      expect(response).to have_http_status(:moved_permanently)
      expect(response).to redirect_to(settings_links_project_path(project, direction: "outgoing"))
    end

    it "keeps the place old alert emails point to" do
      get settings_project_path(project)

      expect(document.at_css("#notifications").text).to include("My notifications")
    end
  end

  describe "the overview" do
    before { sign_in owner }

    it "says how the project stands, offers the first step and shows each page's value" do
      get settings_project_path(project)

      expect(document.at_css(".st-lead").text).to include("Harbor API hasn’t received any data yet.")
      step = document.at_css("section[aria-label='Next step']")
      expect(step.text).to include("Create an API key")
      expect(step.at_css("a[href='#{settings_keys_new_project_path(project)}']").text.strip).to eq("Create a key")
      expect(step.at_css("a[href='#{setup_project_path(project)}']")).to be_present
      expect(row("People").text).to include("1 person")
      expect(row("API keys").at_css("a")["href"]).to eq(settings_keys_project_path(project))
    end

    it "offers the source code step once a key exists and the instance has a GitHub App" do
      create(:api_key, project: project, user: owner)
      allow(Logister::GithubAppConfig).to receive(:configured?).and_return(true)

      get settings_project_path(project)

      expect(document.at_css("section[aria-label='Next step'] a.st-btn-primary")["href"]).to eq(settings_source_connect_project_path(project))
    end

    it "keeps the way to the setup guide when no step is left" do
      create(:api_key, project: project, user: owner)

      get settings_project_path(project)

      expect(document.at_css("section[aria-label='Next step']")).to be_nil
      expect(document.at_css(".st-page-action a")["href"]).to eq(setup_project_path(project))
    end

    it "tells instance admins who sees their group" do
      with_instance_admin(owner) do
        get settings_project_path(project)

        expect(document.text).to include("Only people who administer this Logister see this group.")
        expect(row("Rate limits")).to be_present
      end
    end

    it "points at the deletion while the project is being deleted" do
      purge = Logister::ProjectPurgeRequest.new(project: project, requested_by: owner, enqueue: false).call

      get settings_project_path(project)

      expect(document.at_css(".st-banner a")["href"]).to eq(project_purge_path(purge))
    end
  end

  describe "General" do
    it "lets the owner edit the name and description and shows what cannot change" do
      sign_in owner
      get settings_general_project_path(project)

      form = document.at_css("form[action='#{project_path(project)}'][data-controller='draft']")
      expect(form.at_css("input[name='project[name]']")["value"]).to eq("Harbor API")
      expect(form.at_css("textarea[name='project[description]']")).to be_present
      expect(form.at_css(".st-draft-bar button[type='submit']")).to be_present
      expect(document.css("[name='project[slug]'], [name='project[integration_kind]']")).to be_empty
      expect(row("Project type").text).to include(project.integration_label, "create a new project")
      expect(row("Slug").text).to include(project.slug)
      expect(row("Owner").text).to include(owner.email)
    end

    it "shows the same details to a member without anything to change" do
      member = create(:user)
      create(:project_membership, project: project, user: member)
      sign_in member

      get settings_general_project_path(project)

      expect(document.css("main form[action='#{project_path(project)}']")).to be_empty
      expect(row("Name").text).to include("Harbor API")
      expect(document.text).to include("Only the owner can rename, archive or delete it.")
      expect(document.at_css("#archive-or-delete")).to be_nil
    end

    it "says what archiving stops before it asks" do
      create(:api_key, project: project, user: owner)
      sign_in owner

      get settings_general_project_path(project)

      dialog = document.at_css("#archive_project_dialog")
      expect(dialog.text).to include("accepts no new data and sends no alerts", "Its API key is revoked", "still removes data that is past the periods")
      expect(document.at_css("form[action='#{archive_project_path(project)}']")["data-confirm-dialog"]).to eq("archive_project_dialog")
      expect(row("Delete project").at_css("a")["href"]).to eq(settings_general_delete_project_path(project))
    end

    it "offers to restore an archived project, and says it needs a new key" do
      archived = create(:project, :archived, user: owner)
      sign_in owner

      get settings_general_project_path(archived)

      expect(row("Restore project").text).to include("create a new one afterwards")
      expect(row("Archive project")).to be_nil
      expect(document.at_css(".project-archived-notice").text).not_to include("Restore in settings")
    end
  end

  describe "Setup" do
    it "links to the API keys page instead of repeating it" do
      sign_in owner
      get setup_project_path(project)

      expect(document.at_css("#api-keys a")["href"]).to eq(settings_keys_project_path(project))
      expect(document.at_css("input[name='api_key[name]']")).to be_nil
      expect(document.at_css("nav[aria-label='Project settings']")).to be_nil
    end

    it "asks a member to ask an admin for a key" do
      member = create(:user)
      create(:project_membership, project: project, user: member)
      sign_in member
      get setup_project_path(project)

      expect(document.at_css("#api-keys").text).to include("Ask a project admin")
      expect(document.at_css("#api-keys a")).to be_nil
    end

    it "marks an archived project and leads to its restore" do
      archived = create(:project, :archived, user: owner)
      sign_in owner
      get setup_project_path(archived)

      expect(document.css(".project-archived-notice a").last["href"]).to eq(settings_general_project_path(archived, anchor: "archive-or-delete"))
      expect(document.at_css(".sidebar-action-link")["href"]).to eq(projects_path(filter: "archived"))
    end

    context "with an integration guide" do
      before { sign_in users(:one) }

      it "shows JavaScript-specific integration guidance for logister-js projects" do
        project = create(:project, user: users(:one), integration_kind: "javascript", name: "Node App")

        get setup_project_path(project)

        expect(response).to have_http_status(:success)
        expect(response.body).to include("JavaScript / TypeScript")
        expect(response.body).to include("First event guide", "First event checklist")
        expect(response.body).to include("logister-js")
        expect(response.body).to include("logister-js/express")
        expect(response.body).to include("controlled exception")
        expect(response.body).to include("release, route, and request identifiers")
        expect(response.body).to include("source maps")
        expect(response.body).to include("LOGISTER_RELEASE")
        expect(response.body).to include("https://logister.org/docs/integrations/javascript/")
      end

      it "shows Python-specific integration guidance for logister-python projects" do
        project = create(:project, user: users(:one), integration_kind: "python", name: "Python App")

        get setup_project_path(project)

        expect(response).to have_http_status(:success)
        expect(response.body).to include("Python")
        expect(response.body).to include("First event guide", "First event checklist")
        expect(response.body).to include("logister-python")
        expect(response.body).to include("instrument_fastapi")
        expect(response.body).to include("FastAPI", "Django", "Flask")
        expect(response.body).to include("https://logister.org/docs/integrations/python/")
      end

      it "shows .NET-specific integration guidance for logister-dotnet projects" do
        project = create(:project, user: users(:one), integration_kind: "dotnet", name: "QuriaTime")

        get setup_project_path(project)

        expect(response).to have_http_status(:success)
        expect(response.body).to include(".NET / ASP.NET Core")
        expect(response.body).to include("First event guide", "First event checklist")
        expect(response.body).to include("Logister.AspNetCore")
        expect(response.body).to include("AddLogister")
        expect(response.body).to include("UseLogisterExceptionReporting")
        expect(response.body).to include("LogisterClient")
        expect(response.body).to include("https://logister.org/docs/integrations/dotnet/")
      end
    end

    context "with the CFML guide" do
      before { sign_in users(:two) }

      it "shows CFML-specific integration guidance for CFML projects" do
        get setup_project_path(projects(:two))
        expect(response).to have_http_status(:success)
        expect(response.body).to include("Integration guide")
        expect(response.body).to include("CFML integration docs")
        expect(response.body).to include("Application.cfc.onError()")
        expect(response.body).to include("https://logister.org/docs/integrations/cfml/")
        expect(response.body).to include('target="_blank"')
      end
    end
  end

  describe "feature settings links" do
    let(:project) { projects(:one) }

    context "when signed in as the project owner" do
      before { sign_in users(:one) }

      it "links each browse surface to the settings that configure it" do
        expectations = [
          [ project_path(project), "Project settings", settings_general_project_path(project) ],
          [ inbox_project_path(project), "Issue alerts", settings_notifications_project_path(project, anchor: "error-triage-alerts") ],
          [ activity_project_path(project), "Telemetry setup", setup_project_path(project) ],
          [ insights_project_path(project), "Telemetry setup", setup_project_path(project) ],
          [ performance_project_path(project), "Performance alerts", settings_notifications_project_path(project, anchor: "performance-alerts") ],
          [ monitors_project_path(project), "Monitor alerts", settings_notifications_project_path(project, anchor: "monitor-alerts") ],
          [ deployments_project_path(project), "Deployment settings", settings_source_project_path(project, anchor: "source-repositories") ],
          [ archives_project_path(project), "Archive settings", settings_data_project_path(project, anchor: "archive-center") ]
        ]

        expectations.each do |page_path, label, settings_path|
          get page_path

          expect(response).to have_http_status(:success)
          document = Nokogiri::HTML.parse(response.body)
          link = document.at_css("[data-project-feature-settings='true']")
          expect(link).to be_present
          expect(link.text.strip).to eq(label)
          expect(link["href"]).to eq(settings_path)
          expect(document.at_css(".project-command-panel [data-project-feature-settings='true']")).to be_nil
        end
      end

      it "provides stable deep-link targets for feature alert settings" do
        # Addresses that name one of the old tabs open the same page.
        get settings_notifications_project_path(project, notification_path: "health")
        document = Nokogiri::HTML.parse(response.body)
        expect(document.at_css("#error-triage-alerts")).to be_present
        expect(document.at_css("#performance-alerts")).to be_present
        expect(document.at_css("#monitor-alerts")).to be_present
      end
    end

    context "when signed in as a project viewer" do
      before { sign_in users(:two) }

      it "hides manager-only deployment and archive settings links" do
        get deployments_project_path(project)
        expect(Nokogiri::HTML.parse(response.body).at_css("[data-project-feature-settings='true']")).to be_nil

        get archives_project_path(project)
        expect(Nokogiri::HTML.parse(response.body).at_css("[data-project-feature-settings='true']")).to be_nil
      end

      it "keeps personal inbox notification settings accessible" do
        get inbox_project_path(project)

        link = Nokogiri::HTML.parse(response.body).at_css("[data-project-feature-settings='true']")
        expect(link.text.strip).to eq("Issue alerts")
        expect(link["href"]).to eq(settings_notifications_project_path(project, anchor: "error-triage-alerts"))
      end
    end
  end
end
