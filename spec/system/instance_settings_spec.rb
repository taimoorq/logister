# frozen_string_literal: true

require "rails_helper"

# The instance settings pages in a browser: typed values wait for Save changes,
# switches save at once, checks leave a draft alone, and dialogs guard removals.
RSpec.describe "Instance settings", type: :system do
  include_context "clean instance environment"

  before do
    users(:one).update!(application_admin: true, name: "Dana Kim")
    allow(InstanceConfiguration::Runtime).to receive(:apply!)
    sign_in users(:one)
  end

  def severe_console_messages
    page.driver.browser.logs.get(:browser).select { |entry| entry.level == "SEVERE" }.map(&:message)
  end

  def open_row(title)
    find("summary", text: title, match: :first).click
  end

  it "opens from the main navigation and leads to a page and back" do
    visit dashboard_path
    find("summary", text: "Dana Kim").send_keys(:enter)
    click_link "Instance settings"
    expect(page).to have_current_path(admin_root_path)

    within("main") { click_link "API rate limits", match: :first }
    expect(page).to have_css("h1", text: "API rate limits")
    within("nav[aria-label='Breadcrumb']") { click_link "Instance settings" }
    expect(page).to have_css("h1", text: "Instance settings")
    expect(severe_console_messages).to be_empty
  end

  it "keeps typed values as a draft until they are saved" do
    visit admin_settings_page_path("rate-limits")
    expect(page).to have_no_css(".st-draft-bar")
    open_row "Accepted requests"
    fill_in "Accepted requests", with: "2,400"
    expect(page).to have_css(".st-draft-bar", text: /accepted requests/i)

    within("main") { click_link "Instance settings", match: :first }
    expect(page).to have_css("dialog#settings_leave_dialog[open]")
    click_button "Keep editing"
    click_button "Save changes"

    expect(page).to have_css(".st-banner", text: "Restart the web and worker processes")
    expect(page).to have_css("summary", text: "2,400 a minute")
    expect(page).to have_no_css(".st-draft-bar")
    expect(severe_console_messages).to be_empty
  end

  it "discards a draft on request" do
    visit admin_settings_page_path("rate-limits")
    open_row "Accepted requests"
    fill_in "Accepted requests", with: "9"
    click_link "Discard"

    expect(page).to have_no_css(".st-draft-bar")
    expect(InstanceSetting.count).to eq(0)
  end

  it "opens the row of a refused value and says what to type" do
    visit admin_settings_page_path("rate-limits")
    open_row "Accepted requests"
    fill_in "Accepted requests", with: "lots"
    click_button "Save changes"

    expect(page).to have_css(".st-banner:focus", text: "Nothing was saved")
    expect(page).to have_css(".st-field-error", text: "Type a whole number, 1 or more.")
    expect(page).to have_field("Accepted requests", with: "lots")
    expect(page).to have_css(".st-draft-bar")
  end

  it "saves who can sign up as soon as it is chosen, and returns to the saved choice when refused" do
    visit admin_settings_page_path("sign-up")
    choose "Nobody new"
    expect(page).to have_css("[role='status']", text: "Saved. The sign-up page is closed.")
    expect(InstanceConfiguration.value("authentication.registration_mode")).to eq("closed")
    expect(page).to have_no_css(".st-draft-bar")

    choose "Only certain email domains"
    expect(page).to have_css("[role='status']", text: "Not saved. Add an email domain below and save it, then choose this again.")
    expect(page).to have_checked_field("Nobody new")
  end

  it "checks typed values beside the draft and keeps a typed secret" do
    stub_checks(diagnostic(false, error_class: "Redis::CannotConnectError"))
    visit admin_settings_page_path("jobs")
    find("#setting_background_jobs_redis_url summary").click
    find("#setting_background_jobs_redis_url_field").set("redis://typed.example.com:6379/0")
    click_button "Check: check background jobs"

    expect(page).to have_css(".st-banner", text: "Logister couldn’t reach Redis.")
    expect(page).to have_css("summary", text: "What the check found")
    expect(find("#setting_background_jobs_redis_url_field").value).to eq("redis://typed.example.com:6379/0")
    expect(page).to have_css(".st-draft-bar")
    expect(InstanceSetting.count).to eq(0)

    within("main") { click_link "Instance settings", match: :first }
    expect(page).to have_css("dialog#settings_leave_dialog[open]")
  end

  it "settles what is typed before another button of the page is used" do
    save_settings(:analytics, { "clickhouse.url" => "https://clickhouse.example.com:8443", "clickhouse.mode" => "dual_write" })
    visit admin_settings_page_path("analytics")
    find("#setting_clickhouse_database summary").click
    find("#setting_clickhouse_database_field").set("typed")

    click_button "Stop…"
    expect(page).to have_css("dialog#settings_leave_dialog[open]")
    click_button "Keep editing"
    expect(page).to have_no_css("dialog[open]")
    expect(find("#setting_clickhouse_database_field").value).to eq("typed")
    expect(InstanceConfiguration.value("clickhouse.mode")).to eq("dual_write")

    click_button "Stop…"
    click_button "Leave without saving"
    within("dialog#stop_clickhouse[open]") { click_button "Stop using ClickHouse" }
    expect(page).to have_css(".st-banner:focus", text: "ClickHouse is no longer used")
    expect(InstanceConfiguration.value("clickhouse.mode")).to eq("disabled")
    expect(InstanceConfiguration.value("clickhouse.database")).to eq("logister")
  end

  it "names the variable of a locked setting only when its row is opened" do
    ENV["LOGISTER_PUBLIC_URL"] = "https://errors.example.com"
    visit admin_settings_page_path("instance")

    expect(page).to have_css("summary", text: "https://errors.example.com")
    expect(page).to have_no_text("LOGISTER_PUBLIC_URL")
    open_row "Address of this Logister"
    expect(page).to have_text("Your deploy’s environment sets this with LOGISTER_PUBLIC_URL")
    expect(page).to have_field("Value to fall back on", with: "")
  end

  it "deletes someone's projects only after the typed phrase" do
    sam = create(:user, name: "Sam Ortiz", email: "sam@example.com")
    create(:project, user: sam, name: "Billing API")
    visit admin_users_path
    fill_in "Find a person", with: "sam"
    click_button "Search"
    click_link "sam@example.com"

    click_button "Delete…"
    within "dialog#delete_user[open]" do
      expect(page).to have_text("Billing API, with 0 issues")
      expect(page).to have_button("Delete 1 project", disabled: true)
      click_button "Keep account"
    end
    expect(page).to have_no_css("dialog#delete_user[open]")
    expect(ProjectPurge.count).to eq(0)

    click_button "Delete…"
    within "dialog#delete_user[open]" do
      fill_in "Type delete 1 project to confirm", with: "delete 1 project"
      click_button "Delete 1 project"
    end
    expect(page).to have_css(".st-banner", text: "Billing API is being deleted")
    expect(page).to have_text("1 project still being deleted")
    expect(ProjectPurge.count).to eq(1)
    expect(User.exists?(sam.id)).to be(true)
  end

  it "fits a phone, on every page and with every row open" do
    save_settings(:email, { "email.smtp_username" => "user", "email.smtp_password" => "secret" })
    paths = InstanceConfiguration::Pages.all.map { |page| page.key == :users ? admin_users_path : admin_settings_page_path(page.slug) }
    paths += [ admin_root_path, admin_user_path(users(:two)) ]

    page.driver.browser.execute_cdp("Emulation.setDeviceMetricsOverride", width: 390, height: 844, deviceScaleFactor: 1, mobile: true)
    too_wide = paths.select do |path|
      visit path
      page.execute_script("document.querySelectorAll('main details').forEach((row) => { row.open = true })")
      page.evaluate_script("document.scrollingElement.scrollWidth - document.scrollingElement.clientWidth") > 1
    end

    expect(too_wide).to be_empty
    expect(severe_console_messages).to be_empty
  ensure
    page.driver.browser.execute_cdp("Emulation.clearDeviceMetricsOverride")
  end
end
