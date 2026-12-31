# frozen_string_literal: true

require "rails_helper"

# The instance settings tasks in a browser: the order of their steps, Back, Exit
# and the question before typed values are lost. What each step accepts and
# answers is covered in spec/requests/admin.
RSpec.describe "Instance settings tasks", type: :system do
  include_context "clean instance environment"

  before do
    users(:one).update!(application_admin: true)
    allow(InstanceConfiguration::Runtime).to receive(:apply!)
    sign_in users(:one)
  end

  def expect_step(number, title)
    expect(page).to have_css(".st-task-title", text: title)
    expect(page).to have_css("[aria-current='step']", text: number.to_s)
  end

  # With the keyboard. A click right after a message appeared can miss: the
  # message may still be growing to its full height.
  def press(name)
    find_button(name).send_keys(:enter)
  end

  # Exit asks first, "Keep editing" stays, and leaving forgets what was typed.
  def expect_exit_to_ask(exit_label, path)
    click_link exit_label
    expect(page).to have_css("dialog#settings_leave_dialog[open]", text: "Leave without saving?")
    click_button "Keep editing"
    expect(page).to have_no_css("dialog#settings_leave_dialog[open]")

    click_link exit_label
    click_button "Leave without saving"
    expect(page).to have_current_path(path)
  end

  def expect_page_to_fit_phone
    page.driver.browser.execute_cdp("Emulation.setDeviceMetricsOverride", width: 390, height: 844, deviceScaleFactor: 1, mobile: true)
    widths = page.evaluate_script("[document.scrollingElement.scrollWidth, document.scrollingElement.clientWidth]")
    expect(widths.first).to be <= widths.last + 1
  ensure
    page.driver.browser.execute_cdp("Emulation.clearDeviceMetricsOverride")
  end

  describe "Set up email" do
    it "goes from the server to the sign-in to the test and finishes" do
      stub_checks(diagnostic(true))
      visit admin_settings_page_path("email")
      click_link "Set up email"

      expect_step(1, "Where should Logister send email?")
      expect(page).to have_field("Region")
      expect(page).to have_no_field("SMTP server", exact: true)
      choose "Another SMTP server"
      expect(page).to have_no_field("Region")
      fill_in "SMTP server", with: "smtp.example.com"
      fill_in "Sender address", with: "alerts@example.com"
      expect_page_to_fit_phone
      click_button "Continue to Sign-in"

      expect_step(2, "How does Logister sign in to smtp.example.com?")
      fill_in "Username", with: "mailer"
      fill_in "Password", with: "typed-password"
      click_button "Continue to Check and test"

      expect_step(3, "Check the settings and send a test")
      click_link "Sign-in"
      expect_step(2, "How does Logister sign in to smtp.example.com?")
      expect(page).to have_field("Username", with: "mailer")
      expect(page).to have_field("Password", with: "")
      expect(page).to have_text("The one you typed is kept.")
      click_link "Server"
      expect_step(1, "Where should Logister send email?")
      expect(page).to have_field("SMTP server", with: "smtp.example.com")
      click_button "Continue to Sign-in"
      click_button "Continue to Check and test"

      expect(InstanceSetting.count).to eq(0)
      fill_in "Send the test to", with: "operator@example.com"
      expect_page_to_fit_phone
      click_button "Check, save and send test"
      expect(page).to have_css("h1", text: "Email is set up")
      expect(page).to have_text("One test email was sent straight to operator@example.com.")
      expect(InstanceConfiguration.value("email.smtp_password")).to eq("typed-password")

      click_link "Back to Instance settings"
      expect(page).to have_current_path(admin_root_path)
    end

    it "asks before Exit once something was typed, also on a later step" do
      visit admin_email_setup_path
      click_link "Exit to Email"
      expect(page).to have_current_path(admin_settings_page_path("email"))

      visit admin_email_setup_path
      choose "Another SMTP server"
      fill_in "SMTP server", with: "smtp.example.com"
      fill_in "Sender address", with: "alerts@example.com"
      click_button "Continue to Sign-in"
      expect_step(2, "How does Logister sign in to smtp.example.com?")

      expect_exit_to_ask("Exit to Email", admin_settings_page_path("email"))
      expect(InstanceSetting.count).to eq(0)
    end

    it "brings keyboard focus to what went wrong and puts the previous settings back" do
      save_settings(:email, { "email.smtp_address" => "smtp.old.example.com", "email.smtp_username" => "old", "email.smtp_password" => "old-password", "general.email_from" => "alerts@example.com" })
      stub_checks(diagnostic(true))
      allow_any_instance_of(ActionMailer::MessageDelivery).to receive(:deliver_now).and_raise(Net::SMTPFatalError.new("550"))

      visit admin_email_setup_step_path("sign-in")
      fill_in "Username", with: "new"
      fill_in "Password", with: "new-password"
      click_button "Continue to Check and test"
      click_button "Check, save and send test"

      expect(page).to have_css(".st-banner:focus", text: "The test email wasn’t sent")
      expect(InstanceConfiguration.value("email.smtp_username")).to eq("new")
      press "Put previous settings back"
      expect(page).to have_css(".st-banner", text: "The previous email settings are back in use")
      expect(InstanceConfiguration.value("email.smtp_username")).to eq("old")
    end

    # A morph keeps a message with the same id, so nothing new appears.
    it "goes back to the message under the address when it is refused again" do
      save_settings(:email, { "email.smtp_address" => "smtp.example.com", "email.smtp_username" => "app", "email.smtp_password" => "secret" })
      visit admin_email_test_path
      2.times do
        fill_in "Send the test to", with: ""
        press "Send test"
        expect(page).to have_css("#recipient_error:focus", text: "Type the email address to send the test to.")
      end
    end
  end

  describe "Move dashboards to ClickHouse" do
    def found(complete:)
      diagnostic(complete, healthy: true, ready: true, ready_for_reads: complete, postgres_events: 1200, clickhouse_events: complete ? 1200 : 900, coverage_gap_count: complete ? 0 : 3)
    end

    it "goes through its five steps, saves each one, and switches after a review" do
      results = [ diagnostic(false, healthy: true, ready: false), found(complete: false), found(complete: false), found(complete: true) ]
      allow(InstanceConfiguration::Diagnostics).to receive(:call) { results.shift }
      allow(Logister::ClickhouseSchemaRepairer).to receive(:call).and_return({ loaded_statements: 8, repaired_columns: [], rebuilt_views: [], schema: { ready: true } })

      visit admin_settings_page_path("analytics")
      click_link "Start the move"
      expect_step(1, "Where is your ClickHouse?")
      fill_in "Address", with: "https://clickhouse.example.com:8443"
      expect_exit_to_ask("Exit to Analytics store", admin_settings_page_path("analytics"))

      click_link "Start the move"
      fill_in "Address", with: "https://clickhouse.example.com:8443"
      click_button "Connect and continue"
      expect_step(2, "Create the tables in ClickHouse")
      expect(InstanceConfiguration.value("clickhouse.url")).to eq("https://clickhouse.example.com:8443")

      click_button "Create the tables"
      expect_step(3, "Copy new events to ClickHouse")
      click_button "Start copying new events"
      expect_step(4, "Copy the history and check it")
      expect_page_to_fit_phone

      click_link "Copy new events"
      expect_step(3, "New events are being copied")
      click_link "Exit to Analytics store"
      expect(page).to have_current_path(admin_settings_page_path("analytics"))
      expect(page).to have_text("3 of 5 done")
      click_link "View progress"

      click_button "Check again"
      expect(page).to have_css(".st-banner:focus", text: "ClickHouse isn’t complete yet")
      press "Check again"
      expect_step(5, "Switch dashboards to ClickHouse")
      expect(page).to have_text("PostgreSQL goes on storing events, so you can switch back at any time.")
      expect(InstanceConfiguration.value("clickhouse.mode")).to eq("dual_write")

      click_button "Switch dashboards to ClickHouse"
      expect(page).to have_css("h1", text: "Restart to finish the switch")
      expect(InstanceConfiguration.value("clickhouse.mode")).to eq("read_preferred")

      click_link "Open Analytics store"
      click_button "Stop…"
      expect(page).to have_css("dialog#stop_clickhouse[open]", text: "What is in ClickHouse stays there")
      click_button "Keep using it"
      expect(InstanceConfiguration.value("clickhouse.mode")).to eq("read_preferred")
      click_button "Stop…"
      within("dialog#stop_clickhouse") { click_button "Stop using ClickHouse" }
      expect(page).to have_css(".st-banner", text: "ClickHouse is no longer used")
      expect(InstanceConfiguration.value("clickhouse.mode")).to eq("disabled")
    end
  end

  describe "Set up S3 storage" do
    it "goes from the bucket to its key and finishes" do
      stub_checks(diagnostic(true, service: "s3"))
      visit admin_settings_page_path("archive-storage")
      click_link "Set up S3 storage"
      expect_step(1, "Which bucket should archives go to?")
      fill_in "Bucket", with: "acme-archives"
      click_button "Continue to Access key"

      expect_step(2, "How does Logister open the bucket?")
      click_link "Bucket"
      expect_step(1, "Which bucket should archives go to?")
      expect(page).to have_field("Bucket", with: "acme-archives")
      expect_exit_to_ask("Exit to Archive storage", admin_settings_page_path("archive-storage"))

      click_link "Set up S3 storage"
      expect(page).to have_field("Bucket", with: "")
      fill_in "Bucket", with: "acme-archives"
      click_button "Continue to Access key"
      fill_in "Access key ID", with: "AKIATYPED"
      fill_in "Secret access key", with: "typed-secret"
      expect_page_to_fit_phone
      click_button "Check and save"
      expect(page).to have_css("h1", text: "Archives go to acme-archives")
    end
  end

  describe "Set up the GitHub App" do
    it "goes from the App to its keys and finishes" do
      stub_checks(diagnostic(true, configured: true))
      visit admin_settings_page_path("github")
      click_link "Set up the GitHub App"
      expect_step(1, "Which GitHub App should Logister use?")
      fill_in "App ID", with: "12345"
      fill_in "App’s short name", with: "acme-logister"
      click_button "Continue to Keys"

      expect_step(2, "How does GitHub know it is you?")
      click_link "The App"
      expect(page).to have_field("App ID", with: "12345")
      expect_exit_to_ask("Exit to GitHub App", admin_settings_page_path("github"))

      click_link "Set up the GitHub App"
      fill_in "App ID", with: "12345"
      fill_in "App’s short name", with: "acme-logister"
      click_button "Continue to Keys"
      fill_in "Private key", with: typed_private_key
      fill_in "Webhook secret", with: "hook-secret"
      expect_page_to_fit_phone
      click_button "Check and save"
      expect(page).to have_css("h1", text: "The GitHub App is set up")
    end
  end

  describe "First-run setup" do
    it "goes from the address to background jobs and opens Logister" do
      Installation.current.update!(claimed_by_user: users(:one), claimed_at: Time.current, completed_at: nil, onboarding_required: true)
      stub_checks(diagnostic(true, sidekiq_processes: 1))

      visit dashboard_path
      expect_step(1, "Where do people open this Logister?")
      expect(page).to have_text("Finish the required installation checks before continuing.")
      fill_in "Address of this Logister", with: "https://errors.example.com"
      expect_exit_to_ask("Exit to Instance settings", admin_root_path)

      click_link "Continue setup"
      fill_in "Address of this Logister", with: "https://errors.example.com"
      click_button "Continue to Background jobs"
      expect_step(2, "Check Redis and the workers")
      click_link "Its address"
      expect(page).to have_field("Address of this Logister", with: "https://errors.example.com")
      click_button "Continue to Background jobs"
      expect_page_to_fit_phone
      click_button "Check and finish"
      expect(page).to have_css("h1", text: "This Logister is ready")

      click_link "Create a project"
      expect(page).to have_current_path(new_project_step_path("platform"))
    end
  end
end
