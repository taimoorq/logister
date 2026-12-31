# frozen_string_literal: true

require "rails_helper"

RSpec.describe InstanceSettingsOverview, type: :model do
  include_context "clean instance environment"

  let(:admin) { users(:one) }
  let(:release_update) { nil }

  # Built afresh on every call, so an example can change settings and look again.
  def overview
    described_class.new(release_update: -> { release_update }, version: "4.2.0")
  end

  def page(key)
    overview.page(key)
  end

  def save(section, values)
    InstanceConfiguration.save_section!(section, values: values, clear_keys: [], actor: admin)
  end

  def record_check(section, success: true, summary: "Checked.", details: {}, overrides: {})
    InstanceConfiguration::ServiceChecks.record!(
      section,
      result: InstanceConfiguration::Diagnostics::Result.new(success: success, summary: summary, details: details),
      fingerprint: InstanceConfiguration.fingerprint(section, overrides: overrides),
      actor: admin
    )
  end

  def save_email_sign_in
    save("email", "email.smtp_address" => "smtp.example.com", "email.smtp_username" => "mailer", "email.smtp_password" => "saved-password")
  end

  describe "an instance with nothing saved and nothing checked" do
    it "lists every page with its value in words and its state" do
      rows = overview.pages.map { |row| [ row.key, row.value, row.state, row.state_label ] }

      expect(rows).to eq([
        [ :instance, "logister.org", :working, "Working" ],
        [ :jobs, "Redis and Sidekiq workers", :not_checked, "Not checked" ],
        [ :users, "#{User.count} people", nil, nil ],
        [ :sign_up, "Open to anyone · bot check off", nil, nil ],
        [ :email, "Not set up", :off, "Off" ],
        [ :analytics, "PostgreSQL only", :off, "Off" ],
        [ :archive_storage, "Local disk", :not_checked, "Not checked" ],
        [ :rate_limits, "1,200 a minute per key", nil, nil ],
        [ :github, "Not set up", :off, "Off" ],
        [ :site, "Docs", nil, nil ],
        [ :monitoring, "Not reporting · up to date", nil, nil ]
      ])
    end

    it "groups the pages as the settings navigation does" do
      groups = overview.groups

      expect(groups.map(&:title)).to eq([ "Essentials", "People & access", "Data", "Connected to", "Operations" ])
      expect(groups.first.pages.map { |row| [ row.title, row.slug ] }).to eq([ [ "Instance", "instance" ], [ "Background jobs", "jobs" ] ])
    end

    it "answers to the names the project settings overview uses" do
      expect(overview.rows.map(&:key)).to eq(overview.pages.map(&:key))
      expect(overview.row(:email)).to eq(overview.page(:email))
      expect(overview.groups.first.rows).to eq(overview.groups.first.pages)
      expect(overview.next_step.action_label).to eq(overview.next_step.button_label)
    end

    it "says how the instance stands in one sentence and names one next step" do
      expect(overview).to have_attributes(
        state: :needs_a_look,
        state_label: "Needs a look",
        environment_setting_count: 0,
        sentence: "logister.org is running Logister 4.2.0. Background jobs haven't been checked and email is off."
      )
      expect(overview.next_step).to have_attributes(
        title: "Check background jobs",
        reason: "Redis and the workers haven't been checked yet. The check takes a few seconds and changes nothing.",
        button_label: "Check background jobs",
        page: :jobs,
        slug: "jobs"
      )
    end
  end

  describe "a service that can be checked" do
    it "is off until it is set up" do
      expect(page(:email)).to have_attributes(value: "Not set up", state: :off, state_label: "Off", check: nil)
    end

    it "is not checked once its settings are saved, and working after a check of them passes" do
      save_email_sign_in
      expect(page(:email)).to have_attributes(value: "smtp.example.com", state: :not_checked, state_label: "Not checked")

      record_check("email")
      expect(page(:email)).to have_attributes(value: "smtp.example.com", state: :working, state_label: "Working")
      expect(page(:email).check).to have_attributes(passed?: true, checked_by: admin, summary: "Checked.")
    end

    it "is judged the same way when the environment supplies its settings" do
      ENV["SES_SMTP_USERNAME"] = "AKIAEXAMPLE"
      ENV["SES_SMTP_PASSWORD"] = "environment-secret"

      expect(InstanceSetting.count).to eq(0)
      expect(page(:email)).to have_attributes(value: "Amazon SES", state: :not_checked)

      record_check("email")
      expect(page(:email)).to have_attributes(value: "Amazon SES", state: :working)
      expect(overview.environment_setting_count).to eq(2)
      expect(overview.sentence).to end_with("email is sending. 2 settings come from your deploy's environment.")
    end

    it "takes no account of setup progress" do
      ENV["SES_SMTP_USERNAME"] = "AKIAEXAMPLE"
      ENV["SES_SMTP_PASSWORD"] = "environment-secret"
      step = Installation.current.step_for("email")
      step.save!
      record_check("email")

      expect(step.reload).to be_pending
      expect(page(:email).state).to eq(:working)

      step.mark_skipped!(user: admin)
      expect(page(:email).state).to eq(:working)
    end

    it "needs a look when the last check of the settings in effect failed" do
      save_email_sign_in
      travel_to(Time.zone.local(2026, 12, 12, 14, 2)) { record_check("email", success: false, summary: "The Email check failed.") }
      travel_to(Time.zone.local(2026, 12, 20, 9, 0))

      expect(page(:email)).to have_attributes(state: :needs_a_look, state_label: "Needs a look")
      expect(overview.state).to eq(:needs_a_look)
      expect(overview.sentence).to include("email needs a look.")
      expect(overview.next_step).to have_attributes(
        title: "Look at email",
        reason: "The last test failed on 12 December. The Email check failed.",
        button_label: "Open Email",
        page: :email,
        slug: "email"
      )
    end

    it "gives the year of a failed check from an earlier year" do
      save_email_sign_in
      travel_to(Time.zone.local(2026, 12, 12, 14, 2)) { record_check("email", success: false, summary: "The Email check failed.") }
      travel_to(Time.zone.local(2027, 1, 3, 9, 0))

      expect(overview.next_step.reason).to start_with("The last test failed on 12 December 2026.")
    end

    it "is not checked again once its settings change after a check" do
      save_email_sign_in
      record_check("email")
      record_check("background_jobs")
      save("email", "email.smtp_port" => "2525")

      expect(page(:email).state).to eq(:not_checked)
      expect(overview.next_step).to have_attributes(
        title: "Send a test email",
        reason: "Email hasn't been tested since its settings changed. The test sends one email directly and one through the job queue.",
        button_label: "Send a test email",
        page: :email
      )
    end

    it "does not count a check of values that were never saved" do
      save_email_sign_in
      record_check("email", overrides: { "email.smtp_address" => "smtp.candidate.example.com" })

      expect(page(:email).state).to eq(:not_checked)
    end

    it "needs a look when its settings are half entered" do
      save("email", "email.smtp_username" => "mailer")

      expect(page(:email)).to have_attributes(state: :needs_a_look, problem: "Email has no password, so nothing can be sent.")
      expect(overview.next_step).to have_attributes(title: "Look at email", reason: "Email has no password, so nothing can be sent.")
    end
  end

  describe "the whole instance" do
    it "is working, with no next step, once every service in use has passed its check" do
      record_check("background_jobs")
      record_check("archive_storage")

      expect(overview).to have_attributes(
        state: :working,
        state_label: "Working",
        next_step: nil,
        sentence: "logister.org is running Logister 4.2.0. The essentials are working and email is off."
      )
    end

    it "names the other pages that need a look" do
      save("archive_storage", "archive_storage.service" => "s3")
      save("github", "github.app_id" => "123456")

      expect(overview.sentence).to include("Archive storage and GitHub App need a look.")
    end

    it "reads the running version from the release, then from the packaged version" do
      packaged = Rails.root.join("VERSION").read.strip
      expect(described_class.new(release_update: -> { }).sentence).to start_with("logister.org is running Logister #{packaged}.")

      ENV["LOGISTER_RELEASE"] = "v9.9.9"
      expect(described_class.new(release_update: -> { }).sentence).to start_with("logister.org is running Logister 9.9.9.")
    end
  end

  describe "Instance" do
    it "shows the public host" do
      save("general", "general.public_url" => "https://errors.example.com")

      expect(page(:instance)).to have_attributes(value: "errors.example.com", state: :working)
    end

    it "needs a look when the public address is not a web address" do
      save("general", "general.public_url" => "errors.example.com")

      expect(page(:instance)).to have_attributes(value: "No public address", state: :needs_a_look)
      expect(overview.sentence).to start_with("This instance is running Logister 4.2.0. The essentials need a look and")
      expect(overview.next_step).to have_attributes(title: "Look at the instance address", button_label: "Open Instance", page: :instance)
    end
  end

  describe "Background jobs" do
    it "says how many workers the last check saw" do
      record_check("background_jobs", details: { "sidekiq_processes" => 2 })
      expect(page(:jobs)).to have_attributes(value: "Redis and 2 workers", state: :working)

      travel 1.minute
      record_check("background_jobs", success: false, summary: "No Sidekiq worker is registered.", details: { "sidekiq_processes" => 0 })
      expect(page(:jobs)).to have_attributes(value: "Redis, no workers running", state: :needs_a_look)
      expect(overview.sentence).to include("The essentials need a look")
    end
  end

  describe "Users" do
    it "counts the people and those awaiting confirmation" do
      users(:two).update_columns(confirmed_at: nil)

      expect(page(:users)).to have_attributes(value: "#{User.count} people · 1 awaiting confirmation", state: nil, check: nil)
    end
  end

  describe "Sign-up & protection" do
    {
      "Closed to new accounts · bot check off" => { "authentication.registration_mode" => "closed" },
      "Only example.com · bot check off" => { "authentication.registration_mode" => "allowed_domains", "authentication.registration_allowed_domains" => "example.com" },
      "Only 2 email domains · bot check off" => { "authentication.registration_mode" => "allowed_domains", "authentication.registration_allowed_domains" => "example.com, example.org" },
      "Open to anyone · bot check on" => { "authentication.turnstile_enabled" => "1", "authentication.turnstile_site_key" => "site-key", "authentication.turnstile_secret_key" => "secret-key" }
    }.each do |words, settings|
      it "reads \"#{words}\"" do
        save("authentication", settings)

        expect(page(:sign_up)).to have_attributes(value: words, state: nil)
      end
    end

    it "needs a look when the bot check is on without its keys" do
      save("authentication", "authentication.turnstile_enabled" => "1")

      expect(page(:sign_up)).to have_attributes(
        value: "Open to anyone · bot check off",
        state: :needs_a_look,
        problem: "The bot check is switched on but one of its keys is missing, so it isn't running."
      )
    end

    it "needs a look when sign-up is limited to domains and none is listed" do
      save("authentication", "authentication.registration_mode" => "allowed_domains")

      expect(page(:sign_up)).to have_attributes(value: "Only certain email domains · bot check off", state: :needs_a_look)
      expect(page(:sign_up).problem).to include("nobody new can sign up")
    end
  end

  describe "Analytics store" do
    let(:clickhouse) { { "clickhouse.url" => "https://clickhouse.example.com:8443" } }

    it "is in progress while events are copied to ClickHouse, and says which step is next" do
      save("clickhouse", clickhouse.merge("clickhouse.mode" => "dual_write"))
      expect(page(:analytics)).to have_attributes(value: "Moving to ClickHouse", state: :in_progress, state_label: "Step 1 of 5")

      record_check("clickhouse", success: false, details: { "healthy" => true, "ready" => true, "ready_for_reads" => false })
      expect(page(:analytics)).to have_attributes(value: "Moving to ClickHouse", state: :in_progress, state_label: "Step 4 of 5")
    end

    it "offers the move as the next step once nothing else needs doing" do
      save("clickhouse", clickhouse.merge("clickhouse.mode" => "dual_write"))
      record_check("clickhouse", success: false, details: { "healthy" => true, "ready" => true, "ready_for_reads" => false })
      record_check("background_jobs")
      record_check("archive_storage")

      expect(overview.state).to eq(:working)
      expect(overview.next_step).to have_attributes(
        title: "Continue the move to ClickHouse",
        reason: "Step 4 of 5: copy the history and check it.",
        button_label: "Continue the move",
        page: :analytics,
        slug: "analytics"
      )
    end

    it "needs a look when ClickHouse did not answer during the move" do
      save("clickhouse", clickhouse.merge("clickhouse.mode" => "dual_write"))
      record_check("clickhouse", success: false, details: { "healthy" => false, "ready" => false })

      expect(page(:analytics)).to have_attributes(value: "Moving to ClickHouse", state: :needs_a_look)
      expect(page(:analytics).problem).to include("ClickHouse didn't answer the last check")
    end

    it "is working once dashboards read from ClickHouse, on the strength of the check that allowed the switch" do
      save("clickhouse", clickhouse.merge("clickhouse.mode" => "dual_write"))
      record_check("clickhouse", details: { "healthy" => true, "ready" => true, "ready_for_reads" => true })
      save("clickhouse", "clickhouse.mode" => "read_preferred")

      expect(page(:analytics)).to have_attributes(value: "ClickHouse", state: :working, state_label: "Working")

      save("clickhouse", "clickhouse.url" => "https://other.example.com:8443")
      expect(page(:analytics)).to have_attributes(value: "ClickHouse", state: :not_checked)
    end
  end

  describe "Archive storage" do
    it "names the bucket, and needs a look while S3 has none" do
      save("archive_storage", "archive_storage.service" => "s3")
      expect(page(:archive_storage)).to have_attributes(
        value: "S3, no bucket chosen",
        state: :needs_a_look,
        problem: "Archive storage is set to S3 but no bucket is chosen."
      )

      save("archive_storage", "archive_storage.bucket" => "logister-archives")
      expect(page(:archive_storage)).to have_attributes(value: "S3 bucket logister-archives", state: :not_checked)

      record_check("archive_storage")
      expect(page(:archive_storage)).to have_attributes(value: "S3 bucket logister-archives", state: :working)
    end
  end

  describe "API rate limits" do
    it "puts the limit for each key in words" do
      save("authentication", "authentication.public_api_rate_limit_requests" => "3000", "authentication.public_api_rate_limit_period_seconds" => "30")

      expect(page(:rate_limits)).to have_attributes(value: "3,000 every 30 seconds per key", state: nil)
    end
  end

  describe "GitHub App" do
    it "is partly set up, then counts the projects that use it" do
      save("github", "github.app_id" => "123456")
      expect(page(:github)).to have_attributes(value: "Partly set up", state: :needs_a_look, problem: "The GitHub App has no private key.")

      save("github", "github.private_key" => "-----BEGIN RSA PRIVATE KEY-----\nexample\n-----END RSA PRIVATE KEY-----")
      expect(page(:github)).to have_attributes(value: "Not used by a project yet", state: :not_checked)

      create(:project_github_installation, project: projects(:one))
      record_check("github")
      expect(page(:github)).to have_attributes(value: "Used by 1 project", state: :working)
    end
  end

  describe "Public site" do
    it "lists what the public site has switched on" do
      save("public_site", "public_site.cookie_banner_id" => "banner-1")
      expect(page(:site)).to have_attributes(value: "Docs and cookie banner", state: nil)

      save("public_site", "public_site.google_tag_id" => "G-EXAMPLE")
      expect(page(:site)).to have_attributes(value: "Docs, analytics and cookie banner", state: nil)
    end
  end

  describe "Self-monitoring & updates" do
    before { allow(InstanceConfiguration::Runtime).to receive(:apply!) }

    def connect_self_monitoring
      admin.update!(application_admin: true)
      Logister::SelfMonitoringConnector.call(project: projects(:one), actor: admin)
    end

    it "names the project this instance reports to" do
      connect_self_monitoring

      expect(page(:monitoring)).to have_attributes(value: "Reporting to #{projects(:one).name} · up to date", state: nil)
    end

    it "needs a look when the linked project no longer receives the reports" do
      connect_self_monitoring
      save("observability", "observability.endpoint" => "https://elsewhere.example.com/api/v1/ingest_events")

      expect(page(:monitoring)).to have_attributes(
        value: "Reporting to elsewhere.example.com · up to date",
        state: :needs_a_look,
        problem: "The effective event endpoint does not point to this installation."
      )
    end

    context "when a newer release is out" do
      let(:release_update) { Logister::ReleaseUpdateChecker::Result.new(current_version: "4.2.0", latest_version: "4.3.0") }

      it "says which release is available" do
        expect(page(:monitoring).value).to eq("Not reporting · 4.3.0 available")
      end
    end

    it "says when update checks are off, without asking for the latest release" do
      save("observability", "observability.update_checks_enabled" => "0")
      overview = described_class.new(release_update: -> { raise "not expected" }, version: "4.2.0")

      expect(overview.page(:monitoring).value).to eq("Not reporting · update checks off")
    end
  end
end
