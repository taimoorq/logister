# frozen_string_literal: true

require "rails_helper"

RSpec.describe ProjectSettingsOverview do
  let(:now) { Time.utc(2026, 12, 30, 12, 0, 0) }
  let(:owner) { create(:user) }
  let(:project_admin) { create(:user) }
  let(:member) { create(:user) }
  let(:project) { create(:project, user: owner, name: "Harbor API") }
  let(:github_app_configured) { true }

  before do
    create(:project_membership, project: project, user: project_admin, role: :admin)
    create(:project_membership, project: project, user: member, role: :viewer)
    allow(Logister::GithubAppConfig).to receive(:configured?).and_return(github_app_configured)
  end

  def overview(user = owner, app_admin: false, for_project: project)
    described_class.new(project: for_project, user: user, app_admin: app_admin, now: now)
  end

  def values(subject)
    subject.rows.to_h { |row| [ row.key, row.full_value ] }
  end

  def receive_data(at: now - 2.minutes, for_project: project)
    key = for_project.api_keys.active.first || create(:api_key, project: for_project, user: for_project.user)
    create(:ingest_event, :log, project: for_project, api_key: key, occurred_at: at, created_at: at)
    key
  end

  describe "who sees which pages" do
    manager_pages = %i[general people keys source links data notifications]

    {
      "a member" => [ :member, false, %i[general notifications] ],
      "a project admin" => [ :project_admin, false, manager_pages ],
      "the owner" => [ :owner, false, manager_pages ],
      "a member who administers the instance" => [ :member, true, %i[general notifications limits] ],
      "a project admin who administers the instance" => [ :project_admin, true, manager_pages + [ :limits ] ],
      "an owner who administers the instance" => [ :owner, true, manager_pages + [ :limits ] ]
    }.each do |who, (role, app_admin, pages)|
      it "shows #{who} #{pages.to_sentence}" do
        subject = overview(public_send(role), app_admin: app_admin)

        expect(subject.page_keys).to eq(pages)
        expect(subject.rows.map(&:page)).to eq(pages)
      end
    end

    it "gates every page by a section ProjectSettingsNavigation knows" do
      expect(described_class::PAGES.map { |page| page.fetch(:section) }.uniq - ProjectSettingsNavigation::SECTIONS.keys)
        .to be_empty
    end

    it "reports the roles the gates come from" do
      expect(overview(member)).to have_attributes(owner?: false, manager?: false, instance_admin?: false)
      expect(overview(project_admin)).to have_attributes(owner?: false, manager?: true, instance_admin?: false)
      expect(overview(owner)).to have_attributes(owner?: true, manager?: true, instance_admin?: false)
      expect(overview(member, app_admin: true)).to have_attributes(manager?: false, instance_admin?: true)
    end

    it "groups the rows under their headings and drops empty groups" do
      expect(overview(owner, app_admin: true).groups.map { |group| [ group.key, group.title, group.rows.map(&:key) ] }).to eq([
        [ :project, "Project", %i[general people keys] ],
        [ :connected, "Connected to", %i[source links] ],
        [ :data, "Data", %i[data] ],
        [ :personal, "Only you", %i[notifications] ],
        [ :admins, "Logister admins", %i[limits] ]
      ])
      expect(overview(member).groups.map(&:title)).to eq([ "Project", "Only you" ])
    end

    it "finds a row by page and returns nil for one the person cannot open" do
      expect(overview(owner).row("people")).to have_attributes(title: "People", group: :project)
      expect(overview(member).row(:people)).to be_nil
    end
  end

  describe "the store or host row" do
    {
      ios: "App Store",
      android: "Google Play",
      cloudflare_pages: "Cloudflare Pages"
    }.each do |kind, title|
      it "adds #{title} for a #{kind} project, between Source code and Linked projects" do
        typed = create(:project, kind, user: owner)

        subject = overview(for_project: typed)

        expect(subject.groups.find { |group| group.key == :connected }.rows.map(&:key)).to eq(%i[source store links])
        expect(subject.row(:store)).to have_attributes(title: title, value: "Not connected", detail: nil)
      end
    end

    %i[ruby python javascript dotnet cfml http_api].each do |kind|
      it "has none for a #{kind} project" do
        expect(overview(for_project: create(:project, kind, user: owner)).page_keys).not_to include(:store)
      end
    end

    it "hides it from members" do
      typed = create(:project, :ios, user: owner)
      create(:project_membership, project: typed, user: member)

      expect(overview(member, for_project: typed).page_keys).to eq(%i[general notifications])
    end

    it "names the connected app or site" do
      site = create(:project, :cloudflare_pages, user: owner)
      create(:project_integration_setting, project: site, enabled: true, external_project_name: "marketing-site")

      expect(overview(for_project: site).row(:store)).to have_attributes(value: "Connected", detail: "marketing-site")
    end

    it "stays not connected while the connection is a draft" do
      site = create(:project, :cloudflare_pages, user: owner)
      create(:project_integration_setting, project: site, enabled: false)

      expect(overview(for_project: site).row(:store).value).to eq("Not connected")
    end
  end

  describe "row values" do
    it "describes a new project" do
      expect(values(overview(owner, app_admin: true))).to eq(
        general: "Harbor API · Ruby gem",
        people: "3 people",
        keys: "No active keys",
        source: "Not connected",
        links: "Not linked",
        data: "Events kept 30 days",
        notifications: "New and reopened errors",
        limits: "Instance default · 1,200 a minute"
      )
    end

    it "describes a project in use" do
      create(:api_key, project: project, user: owner, last_used_at: now - 2.minutes)
      create(:api_key, project: project, user: owner, last_used_at: now - 3.days)
      create(:api_key, project: project, user: owner)
      create(:api_key, :revoked, project: project, user: owner, last_used_at: now - 1.minute)
      create(:project_source_repository, project: project, full_name: "example-org/harbor-api")
      create(:project_retention_policy, project: project, hot_retention_days: 14, archive_enabled: true, archive_before_delete: true)
      ProjectNotificationPreference.for(user: owner, project: project).update!(digest_frequency: "weekly")
      project.update!(public_api_rate_limit_requests_override: 6_000)

      expect(values(overview(owner, app_admin: true))).to include(
        keys: "3 active · used 2 minutes ago",
        source: "example-org/harbor-api",
        data: "Events kept 14 days · archived first",
        notifications: "New and reopened errors · weekly summary",
        limits: "Own limit · 6,000 a minute"
      )
    end

    it "counts one person and one day in the singular" do
      solo = create(:project, user: owner)
      create(:project_retention_policy, project: solo, hot_retention_days: 1)

      expect(values(overview(for_project: solo))).to include(people: "1 person", data: "Events kept 1 day")
    end

    it "says a key that never delivered is not used yet" do
      create(:api_key, project: project, user: owner)

      expect(overview.row(:keys)).to have_attributes(value: "1 active", detail: "not used yet")
    end

    it "counts several repositories and ignores disabled ones" do
      create(:project_source_repository, project: project, full_name: "example-org/api")
      create(:project_source_repository, project: project, full_name: "example-org/web")
      create(:project_source_repository, project: project, full_name: "example-org/old", enabled: false)

      expect(overview.row(:source).value).to eq("2 repositories")
    end

    describe "linked projects" do
      let(:pairs) { [ { "source" => "production", "target" => "production" } ] }
      let(:web) { create(:project, user: owner, name: "Harbor Web") }
      let(:ios) { create(:project, :ios, user: owner, name: "Harbor iOS") }
      let(:billing) { create(:project, user: owner, name: "Billing") }

      it "names a single project that sends requests here" do
        ProjectLink.create!(source_project: web, target_project: project, environment_pairs: pairs)

        expect(overview.row(:links)).to have_attributes(value: "Harbor Web", detail: "sends requests here")
      end

      it "names a single project this one calls" do
        ProjectLink.create!(source_project: project, target_project: billing, environment_pairs: pairs)

        expect(overview.row(:links)).to have_attributes(value: "Billing", detail: "gets requests from here")
      end

      it "counts several links by direction" do
        ProjectLink.create!(source_project: web, target_project: project, environment_pairs: pairs)
        ProjectLink.create!(source_project: ios, target_project: project, environment_pairs: pairs)

        expect(overview.row(:links).full_value).to eq("2 projects · all send requests here")

        ProjectLink.create!(source_project: project, target_project: billing, environment_pairs: pairs)

        expect(overview.row(:links).full_value).to eq("3 projects · 2 send requests here")
      end

      it "ignores links between other projects" do
        ProjectLink.create!(source_project: web, target_project: billing, environment_pairs: pairs)

        expect(overview.row(:links).value).to eq("Not linked")
      end
    end

    describe "my notifications" do
      def notification_value(changes)
        ProjectNotificationPreference.for(user: member, project: project).update!(changes)
        overview(member).row(:notifications).full_value
      end

      everything_off = {
        first_occurrence_enabled: false, regression_enabled: false, monitor_alerts_enabled: false,
        workflow_mode: "off", digest_frequency: "none"
      }

      {
        "New and reopened errors" => {},
        "New errors" => { regression_enabled: false },
        "Reopened errors · daily summary" => { first_occurrence_enabled: false, digest_frequency: "daily" },
        "Other alerts only" => { first_occurrence_enabled: false, regression_enabled: false },
        "Weekly summary" => everything_off.merge(digest_frequency: "weekly"),
        "Off" => everything_off
      }.each do |words, changes|
        it "reads #{words.inspect}" do
          expect(notification_value(changes)).to eq(words)
        end
      end

      it "is each person's own choice, and does not save defaults for someone who has made none" do
        ProjectNotificationPreference.for(user: owner, project: project).update!(regression_enabled: false)

        expect(overview(owner).row(:notifications).value).to eq("New errors")
        expect { expect(overview(member).row(:notifications).value).to eq("New and reopened errors") }
          .not_to change(ProjectNotificationPreference, :count)
      end
    end

    describe "rate limits" do
      it "puts an unusual period into words" do
        project.update!(public_api_rate_limit_period_seconds_override: 10)

        expect(overview(owner, app_admin: true).row(:limits).full_value).to eq("Own limit · 1,200 every 10 seconds")
      end
    end
  end

  describe "when the instance has no GitHub App" do
    let(:github_app_configured) { false }

    it "says source code is not available yet and why" do
      expect(overview.row(:source)).to have_attributes(
        value: "Not available yet",
        detail: "GitHub isn’t set up on this Logister"
      )
    end

    it "still shows a repository that was connected by hand" do
      create(:project_source_repository, project: project, full_name: "example-org/harbor-api")

      expect(overview.row(:source).value).to eq("example-org/harbor-api")
    end

    it "does not offer connecting source code as the next step" do
      receive_data

      expect(overview.next_step).to be_nil
    end
  end

  describe "the sentence of state" do
    it "says a project with no data is waiting for it" do
      expect(overview).to have_attributes(state: :waiting, sentence: "Harbor API hasn’t received any data yet.")
    end

    it "says a project that got data in the last day is live" do
      receive_data(at: now - 23.hours)

      expect(overview).to have_attributes(state: :receiving, sentence: "Harbor API is live and receiving data.")
    end

    it "says how long a quiet project has been quiet" do
      receive_data(at: now - 3.days)

      expect(overview).to have_attributes(state: :quiet, sentence: "Harbor API last received data 3 days ago.")
    end

    it "says an archived project accepts nothing" do
      receive_data
      project.archive!

      expect(overview).to have_attributes(
        state: :archived,
        sentence: "Harbor API is archived, so it accepts no new data and sends no alerts."
      )
    end

    it "says a project being deleted is being deleted" do
      project.update!(archived_at: now, purge_requested_at: now)

      expect(overview).to have_attributes(state: :deleting, sentence: "Harbor API is being deleted.")
    end

    it "adds people and retention for those who manage the project" do
      expect(overview(owner).detail).to eq("3 people have access, and events are kept for 30 days before they are removed.")
      expect(overview(project_admin).detail).to eq(overview(owner).detail)
    end

    it "says events are archived when deletion waits for an archive" do
      create(:project_retention_policy, project: project, hot_retention_days: 90, archive_enabled: true, archive_before_delete: true)

      expect(overview.detail).to eq("3 people have access, and events are kept for 90 days before they are archived.")
    end

    it "says one person has access to a project nobody else can open" do
      solo = create(:project, user: owner)

      expect(overview(for_project: solo).detail).to start_with("1 person has access, and")
    end

    it "keeps people and retention from members" do
      expect(overview(member).detail).to be_nil
      expect(overview(member, app_admin: true).detail).to be_nil
    end
  end

  describe "the next step" do
    it "starts with an API key, as the first of two recommended steps" do
      expect(overview.next_step).to have_attributes(
        key: :create_key,
        title: "Create an API key",
        action_label: "Create a key",
        page: :keys,
        task: :new,
        remaining: 2,
        total: 2
      )
      expect(overview.next_step.reason).to start_with("Harbor API can’t receive data until")
    end

    it "then offers source code, in the words on the screen" do
      receive_data

      expect(overview.next_step).to have_attributes(
        key: :connect_source,
        title: "Connect your source code",
        reason: "Stack frames will open the exact line on GitHub. It takes about two minutes, " \
                "and you choose which repositories Logister can read.",
        short_reason: "Stack traces then show the code around each line.",
        action_label: "Connect GitHub",
        page: :source,
        task: :connect,
        remaining: 1,
        total: 2
      )
    end

    it "is the same for a project admin as for the owner" do
      expect(overview(project_admin).next_step).to eq(overview(owner).next_step)
    end

    it "offers nothing once the recommended steps are done" do
      receive_data
      create(:project_source_repository, project: project)

      expect(overview.next_step).to be_nil
    end

    it "offers members nothing, whatever is left to do" do
      expect(overview(member).next_step).to be_nil
      expect(overview(member, app_admin: true).next_step).to be_nil
    end

    it "offers nothing on an archived project or one being deleted" do
      project.archive!
      expect(overview.next_step).to be_nil

      project.update!(purge_requested_at: now)
      expect(overview.next_step).to be_nil
    end

    {
      ios: [ "Connect App Store", :app_store_connect ],
      android: [ "Connect Google Play", :google_play ]
    }.each do |kind, (title, provider)|
      it "adds the store as a third step for a #{kind} project" do
        app = create(:project, kind, user: owner)
        receive_data(for_project: app)
        create(:project_source_repository, project: app)

        expect(overview(for_project: app).next_step).to have_attributes(
          key: :connect_store, title: title, action_label: title, page: :store, task: nil, remaining: 1, total: 3
        )

        setting = ProjectIntegrationSetting.for(project: app, provider: provider)
        setting.assign_attributes(enabled: true, account_id: "issuer", external_project_id: "com.example.app",
                                  external_project_name: "Example", credential_reference: "LOGISTER_INTEGRATION_STORE_KEY")
        setting.save!(validate: false)

        expect(overview(for_project: app).next_step).to be_nil
      end
    end

    it "does not recommend the Cloudflare Pages connection, which has no importer yet" do
      site = create(:project, :cloudflare_pages, user: owner)
      receive_data(for_project: site)
      create(:project_source_repository, project: site)

      expect(overview(for_project: site).next_step).to be_nil
    end

    it "only ever opens a settings page, never Setup" do
      pages = described_class::PAGES.map { |page| page.fetch(:key) }
      projects = [ project, create(:project, :ios, user: owner), create(:project, :android, user: owner) ]

      steps = projects.flat_map do |candidate|
        first = overview(for_project: candidate).next_step
        receive_data(for_project: candidate)
        second = overview(for_project: candidate).next_step
        create(:project_source_repository, project: candidate)
        [ first, second, overview(for_project: candidate).next_step ]
      end.compact

      expect(steps.map(&:key).uniq).to contain_exactly(:create_key, :connect_source, :connect_store)
      expect(steps.map(&:page)).to all(be_in(pages))
    end
  end

  describe "cost" do
    def read_everything(subject)
      [ subject.sentence, subject.detail, subject.next_step, subject.groups, subject.page_keys ]
    end

    it "uses the same number of queries for a busy project as for an empty one" do
      empty = create(:project, user: owner)
      empty_queries = capture_sql { read_everything(overview(owner, app_admin: true, for_project: empty)) }

      key = receive_data
      insert_events(project:, api_key: key, times: Array.new(200) { |index| now - index.minutes }, event_type: :log)
      create_list(:api_key, 5, project: project, user: owner)
      create_list(:project_membership, 5, project: project)
      create_list(:error_group, 20, project: project)
      2.times { |index| create(:project_source_repository, project: project, full_name: "example-org/repo-#{index}") }
      busy_queries = capture_sql { read_everything(overview(owner, app_admin: true)) }

      expect(busy_queries.size).to eq(empty_queries.size)
      expect(busy_queries.size).to be <= 12
      expect(busy_queries.grep(/COUNT\(\*\)/).grep(/ingest_events|trace_spans|error_groups/)).to be_empty
    end

    it "asks nothing twice" do
      subject = overview(owner, app_admin: true)
      read_everything(subject)

      expect(capture_sql { read_everything(subject) }).to be_empty
    end

    it "loads only what a member's two rows need" do
      subject = overview(member)

      expect(capture_sql { subject.groups }.size).to be <= 3
    end
  end
end
