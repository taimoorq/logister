# frozen_string_literal: true

require "rails_helper"

# The settings pages for what a project is connected to, its data, one
# person's notifications and its limits, as only a browser can show them: step
# order, Back and Exit, the question before a draft is left, switches that save
# in their row, dialogs, focus after a refusal, and the phone layout. What the
# server answers, who may open what and every message are in the request specs.
RSpec.describe "Project connections, data and notifications in a browser", type: :system do
  let(:owner) { create(:user, name: "Dana Kim", email: "dana@example.com") }
  let(:project) { create(:project, user: owner, name: "Harbor API", slug: "harbor-api") }

  def severe_console_messages
    page.driver.browser.logs.get(:browser).select { |entry| entry.level == "SEVERE" }.map(&:message).grep_v(/favicon\.ico/)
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

  before { sign_in_with_completed_tours(owner, "project-settings") }

  describe "the Connect GitHub task" do
    let(:installation) { create(:github_installation, installed_by: owner, account_login: "example-org") }

    before do
      allow(Logister::GithubAppConfig).to receive_messages(configured?: true, install_url: "https://github.com/apps/logister/installations/new")
      %w[billing docs harbor-api harbor-web infra mobile].each { |name| create(:github_repository, github_installation: installation, full_name: "example-org/#{name}") }
    end

    it "goes from the account to the repositories to the paths, and ends on Source code" do
      visit settings_source_project_path(project)
      click_link "Connect GitHub"
      expect(page).to have_css("h1:focus", text: "Which GitHub account has the code?")
      expect(page).to have_css("[aria-current='step']", text: "Choose account")
      click_button "Use example-org"

      expect(page).to have_css("h1:focus", text: "Pick the repositories Harbor API runs")
      expect(page).to have_css("[aria-current='step']", text: "Pick repositories")
      expect(page).to have_button("Connect repositories")
      click_button "Connect repositories"
      expect(page).to have_css("[role='alert']:focus", text: "Pick at least one repository.")

      fill_in "Find a repository", with: "harbor"
      expect(page).to have_text("Showing 2 of 6.")
      expect(page).to have_no_text("example-org/billing")
      check "example-org/harbor-api"
      expect(page).to have_button("Connect 1 repository")
      fill_in "Find a repository", with: "docs"
      expect(page).to have_field("example-org/harbor-api", checked: true)
      check "example-org/docs"
      click_button "Connect 2 repositories"

      expect(page).to have_css("h1:focus", text: "Check where the code lives")
      expect(page).to have_css("[aria-current='step']", text: "Check paths")
      within("fieldset", text: "example-org/harbor-api") { fill_in "Source root", with: "packages/api" }
      click_button "Save paths"

      expect(page).to have_css(".st-banner-success:focus", text: "docs and harbor-api are connected")
      expect(page).to have_current_path(settings_source_project_path(project))
      expect(page).to have_text("Branch main · code in packages/api")
      expect(severe_console_messages.grep_v(/422/)).to be_empty
    end

    it "asks before picks are lost, and Back keeps the account" do
      visit settings_source_connect_repositories_project_path(project, account: installation.uuid)
      check "example-org/infra"
      click_link "Exit to Source code"
      expect(page).to have_css("dialog[open]", text: "The repositories you picked have not been connected.")
      click_button "Stay here"
      click_link "Choose account"
      click_button "Leave"

      expect(page).to have_css("h1", text: "Which GitHub account has the code?")
      expect(page).to have_field("example-org", checked: true)
      click_link "Cancel"
      expect(page).to have_css("h1", text: "Source code")
      expect(project.source_repositories).to be_empty
    end

    it "keeps picks while it syncs from GitHub, and lets someone skip the paths" do
      allow(Github::InstallationSync).to receive(:resync) { create(:github_repository, github_installation: installation, full_name: "example-org/new-one") }
      visit settings_source_connect_repositories_project_path(project, account: installation.uuid)
      check "example-org/infra"
      click_button "Sync from GitHub"
      expect(page).to have_field("example-org/new-one", checked: false)
      expect(page).to have_field("example-org/infra", checked: true)

      click_button "Connect 1 repository"
      click_link "Skip this step"
      expect(page).to have_css(".st-banner-success", text: "infra is connected")
    end

    it "disconnects the account after a dialog that names what leaves" do
      create(:project_github_installation, project: project, github_installation: installation, linked_by: owner)
      github_repository = installation.github_repositories.find_by!(full_name: "example-org/harbor-api")
      create(:project_source_repository, project: project, github_installation: installation, github_repository: github_repository, full_name: "example-org/harbor-api")

      visit settings_source_project_path(project)
      find("button[aria-label='Disconnect example-org']").click
      expect(page).to have_css("dialog[open]", text: "Stack frames in Harbor API stop opening in example-org/harbor-api.")
      expect(page).to have_css("button:focus", text: "Keep it connected")
      click_button "Disconnect example-org"

      expect(page).to have_css(".st-banner-success:focus", text: "example-org is disconnected from Harbor API")
      expect(project.source_repositories).to be_empty
    end
  end

  describe "a repository's own page" do
    let!(:repository) { create(:project_source_repository, project: project, full_name: "example-org/harbor-api") }

    before { allow(Logister::GithubAppConfig).to receive(:configured?).and_return(true) }

    it "keeps the typed paths apart from the switch that saves at once" do
      visit settings_source_repository_project_path(project, repository)
      fill_in "Source root", with: "../outside"
      find("[role='switch']").click
      expect(page).to have_css("[role='status']", text: "Saved. Stack frames no longer open in it")
      expect(page).to have_field("Source root", with: "../outside")
      expect(page).to have_css(".st-draft-bar", text: "You changed the source root.")

      click_button "Save changes"
      expect(page).to have_css("[role='alert']:focus", text: "Source root cannot include path traversal")
      fill_in "Source root", with: "packages/api"
      click_button "Save changes"
      expect(page).to have_css(".st-banner-success:focus", text: "harbor-api is saved")
      expect(repository.reload).to have_attributes(source_root: "packages/api", enabled: false)
    end

    it "settles typed paths before the repository is removed" do
      visit settings_source_repository_project_path(project, repository)
      fill_in "Source root", with: "packages/api"
      click_button "Remove…"
      expect(page).to have_css("dialog[open]", text: "Leave without saving?")
      click_button "Leave without saving"
      expect(page).to have_css("dialog[open]", text: "Remove example-org/harbor-api from Harbor API?")
      click_button "Remove repository"
      expect(page).to have_css(".st-banner-success:focus", text: "example-org/harbor-api is no longer connected")
      expect(project.source_repositories).to be_empty
    end
  end

  describe "adding a repository by name" do
    it "asks before leaving and ends on Source code" do
      visit settings_source_project_path(project)
      click_link "Add a repository by name"
      fill_in "Repository", with: "example-org"
      click_link "Exit to Source code"
      expect(page).to have_css("dialog[open]", text: "The repository has not been added.")
      click_button "Stay here"
      click_button "Add repository"
      expect(page).to have_css("[role='alert']:focus", text: "The repository wasn’t added")

      fill_in "Repository", with: "example-org/harbor-api"
      click_button "Add repository"
      expect(page).to have_css(".st-banner-success:focus", text: "example-org/harbor-api is added")
    end
  end

  describe "the store connection" do
    let(:project) { create(:project, :android, user: owner, name: "Harbor Android") }

    it "connects, turns importing off in its row and disconnects through the dialog" do
      visit settings_store_project_path(project)
      click_link "Connect Google Play"
      expect(page).to have_css("h1:focus", text: "Connect Google Play")
      fill_in "Package name", with: "com.example.harbor"
      click_link "Exit to Google Play"
      expect(page).to have_css("dialog[open]", text: "What you typed here has not been saved.")
      click_button "Stay here"
      fill_in "Name of the server variable with the key", with: "SECRET_KEY_BASE"
      click_button "Connect Google Play"
      expect(page).to have_css("[role='alert']:focus", text: "Google Play wasn’t connected")

      fill_in "Name of the server variable with the key", with: "LOGISTER_INTEGRATION_PLAY"
      check "Production"
      click_button "Connect Google Play"
      expect(page).to have_css(".st-banner-success:focus", text: "Google Play is connected")
      expect(page).to have_css(".st-pill", text: "Waiting for data")

      find("#store_enabled_switch").click
      expect(page).to have_css("[role='status']", text: "Saved. Imports are off")

      click_button "Disconnect…"
      expect(page).to have_css("dialog[open]", text: "Disconnect Google Play from Harbor Android?")
      click_button "Disconnect Google Play"
      expect(page).to have_css(".st-banner-success:focus", text: "Google Play is disconnected from Harbor Android")
      expect(project.integration_settings).to be_empty
    end
  end

  describe "linking a project" do
    let!(:ios) { create(:project, :ios, user: owner, name: "Harbor iOS", cross_project_correlations_enabled: true) }

    before { allow(ProjectCorrelationPolicy).to receive(:instance_enabled?).and_return(true) }

    it "asks for the project, then the environments, and unlinks through the dialog" do
      visit settings_links_project_path(project)
      find("#related_requests_switch").click
      expect(page).to have_css("[role='status']", text: "Saved. Related requests are on for Harbor API")

      click_link "Link a project"
      expect(page).to have_css("[aria-current='step']", text: "Choose project")
      select "Harbor iOS — iOS app (#{ios.slug})", from: "App project"
      click_button "Match environments"
      expect(page).to have_css("h1:focus", text: "Which environments talk to each other?")
      expect(page).to have_css("[aria-current='step']", text: "Match environments")

      select "production", from: "Harbor iOS environment"
      click_link "Exit to Linked projects"
      expect(page).to have_css("dialog[open]", text: "Harbor iOS and Harbor API have not been linked.")
      click_button "Stay here"
      click_link "Choose project"
      click_button "Leave"
      expect(page).to have_select("App project", selected: "Harbor iOS — iOS app (#{ios.slug})")
      click_button "Match environments"

      select "Another name…", from: "Harbor iOS environment"
      fill_in "Exact name of the Harbor iOS environment", with: "testflight"
      select "production", from: "Harbor API environment"
      click_button "Link Harbor iOS to Harbor API"
      expect(page).to have_css(".st-banner-success:focus", text: "Harbor iOS is linked to Harbor API")
      expect(page).to have_text("iOS app · testflight to production")

      find("button[aria-label='Unlink Harbor iOS']").click
      expect(page).to have_css("dialog[open]", text: "Unlink Harbor iOS from Harbor API?")
      expect(page).to have_css("button:focus", text: "Keep the link")
      click_button "Unlink Harbor iOS"
      expect(page).to have_css(".st-banner-success:focus", text: "Harbor iOS is no longer linked to Harbor API")
      expect(ProjectLink.count).to eq(0)
      expect(severe_console_messages).to be_empty
    end
  end

  describe "changing how long events are kept" do
    let(:policy) { ProjectRetentionPolicy.for(project: project) }

    before do
      policy.update!(archive_enabled: true, archive_before_delete: true)
      create_list(:ingest_event, 3, :log, project: project, occurred_at: 20.days.ago)
    end

    it "shows the cost of each choice before it is saved" do
      visit settings_data_project_path(project)
      click_link "Events"
      expect(page).to have_css("h1:focus", text: "How long should events be kept?")
      expect(page).to have_text("This is how long events are kept now")

      choose "14 days"
      expect(page).to have_text("Shortening to 14 days removes about 3 events at the next cleanup")
      expect(page).to have_button("Keep events for 14 days")
      choose "90 days"
      expect(page).to have_text("Keeping events for 90 days removes nothing extra")
      click_link "Cancel"
      expect(page).to have_css("dialog[open]", text: "Events are still kept for 30 days.")
      click_button "Stay here"

      choose "14 days"
      expect(page).to have_text("They are archived first")
      click_button "Keep events for 14 days"
      expect(page).to have_css(".st-banner-success:focus", text: "Events are now kept for 14 days")
      expect(page).to have_text("Events are kept for 14 days and traces for 30 days")
      expect(policy.reload.hot_retention_days).to eq(14)
      expect(severe_console_messages).to be_empty
    end

    it "keeps the sentence, the second switch and the warning in step with the first" do
      visit settings_data_project_path(project)
      find("#archive_enabled_switch").click
      expect(page).to have_css("[role='status']", text: "Both are off, so old data is removed without a copy")
      expect(page).to have_css("#archive_before_delete_switch:disabled")
      expect(page).to have_css("#data_health", text: "Not archived")

      find("#archive_enabled_switch").click
      expect(page).to have_css("#data_notice", text: "Nothing is archived right now")
      find("#archive_before_delete_switch:not(:disabled)").click
      expect(page).to have_css("#archive_before_delete_status", text: "The next cleanup archives first")
      expect(page).to have_no_css("#data_notice .st-banner")
      expect(page).to have_css("#data_sentence", text: "then archived and removed")
      expect(policy.reload).to have_attributes(archive_enabled: true, archive_before_delete: true)
    end
  end

  describe "My notifications" do
    let(:preference) { ProjectNotificationPreference.for(user: owner, project: project) }

    it "saves switches in their row, and typed limits as a draft on their own page" do
      preference.unsubscribe_from_project_email!
      visit settings_notifications_project_path(project)
      find("#noisy_error_switch").click
      expect(page).to have_css("#noisy_error_status", text: "Saved")
      expect(page).to have_css("#notification_sentence", text: "You hear at once about noisy errors.")

      find("a[aria-label='Change when one error is noisy']").click
      expect(page).to have_css("h1", text: "Noisy error")
      fill_in "Events of one error", with: "40"
      within("nav[aria-label='Breadcrumb']") { click_link "My notifications" }
      expect(page).to have_css("dialog[open]", text: "Leave without saving?")
      click_button "Keep editing"
      click_button "Save changes"
      expect(page).to have_css(".st-banner-success:focus", text: "Noisy error is saved")
      expect(preference.reload).to have_attributes(frequent_error_enabled: true, frequent_error_threshold_count: 40)

      find("#assigned_work_choice").select("Every issue")
      expect(page).to have_css("#assigned_work_status", text: "Saved")
      expect(preference.reload.workflow_mode).to eq("all_project")
      expect(severe_console_messages).to be_empty
    end
  end

  describe "Rate limits" do
    around do |example|
      original = ENV["LOGISTER_ADMIN_EMAILS"]
      ENV["LOGISTER_ADMIN_EMAILS"] = "dana@example.com"
      example.run
    ensure
      ENV["LOGISTER_ADMIN_EMAILS"] = original
    end

    it "sets a limit and goes back to the default" do
      visit settings_limits_project_path(project)
      click_link "Set a limit for this project"
      expect(page).to have_css("h1:focus", text: "How much may Harbor API send?")
      fill_in "Accepted requests", with: "3000"
      click_link "Exit to Rate limits"
      expect(page).to have_css("dialog[open]", text: "The limit of Harbor API has not changed.")
      click_button "Stay here"
      click_button "Save limit"
      expect(page).to have_css(".st-banner-success:focus", text: "Harbor API has its own limit now")

      click_button "Use the default…"
      expect(page).to have_css("dialog[open]", text: "Use the instance default for Harbor API?")
      within("dialog[open]") { click_button "Use the default" }
      expect(page).to have_css(".st-banner-success:focus", text: "Harbor API follows the instance default again")
      expect(project.reload.public_api_rate_limit_requests_override).to be_nil
    end
  end

  describe "on a phone" do
    it "fits every page and task at 390 pixels" do
      allow(Logister::GithubAppConfig).to receive_messages(configured?: true, install_url: "https://github.com/apps/logister/installations/new")
      allow(ProjectCorrelationPolicy).to receive(:instance_enabled?).and_return(true)
      project = create(:project, :ios, user: owner, name: "Harbor iOS", cross_project_correlations_enabled: true)
      installation = create(:github_installation, installed_by: owner, account_login: "example-organisation")
      create(:project_github_installation, project: project, github_installation: installation, linked_by: owner)
      github_repository = create(:github_repository, github_installation: installation, full_name: "example-organisation/harbor-api-with-a-long-name")
      repository = create(:project_source_repository, project: project, github_installation: installation, github_repository: github_repository, full_name: github_repository.full_name)
      create(:project_integration_setting, project: project, provider: "app_store_connect", enabled: true, external_project_id: "com.example.harbor.bookings.production",
             account_id: "69a6de7e-1111-2222-3333-444455556666", external_project_name: "KEY123", credential_reference: "LOGISTER_INTEGRATION_APP_STORE_CONNECT_KEY")
      backend = create(:project, user: owner, name: "Harbor Billing and Payments")
      ProjectLink.connect!(actor: owner, source: project, target: backend, environment_pairs: [ { "source" => "production", "target" => "production" } ])
      create(:telemetry_archive, project: project, scope: "hot_events", rows: 7, bytes: 2_048, objects: [ { "key" => "telemetry/#{"long-key-" * 12}.jsonl.gz", "rows" => 7, "bytes" => 2_048 } ])

      paths = [
        settings_source_project_path(project), settings_source_access_project_path(project), settings_source_repository_project_path(project, repository),
        settings_source_add_project_path(project), settings_source_connect_project_path(project), settings_source_connect_repositories_project_path(project, account: installation.uuid),
        settings_source_connect_paths_project_path(project, repositories: [ repository.uuid ]), settings_store_project_path(project), settings_store_connect_project_path(project),
        settings_links_project_path(project), settings_links_new_project_path(project), settings_links_new_environments_project_path(backend, peer_project_uuid: project.uuid, direction: "incoming"),
        settings_data_project_path(project), settings_data_period_project_path(project, "events"), settings_data_coverage_project_path(project), settings_data_archives_project_path(project),
        settings_notifications_project_path(project), *ProjectNotificationsHelper::RULES.map { |rule| settings_notifications_rule_project_path(project, rule.key) }
      ]
      as_phone do
        paths.each do |path|
          visit path
          expect(page).to have_css("h1"), path
          expect_page_to_fit_viewport
        end
      end
      expect(severe_console_messages).to be_empty
    end
  end
end
