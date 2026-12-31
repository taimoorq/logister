# frozen_string_literal: true

require "rails_helper"

# Moving dashboards to ClickHouse and going back.
RSpec.describe "Move dashboards to ClickHouse", type: :request do
  include_context "clean instance environment"

  let(:admin) { users(:one) }
  let(:connection) { { "clickhouse.url" => "https://clickhouse.example.com:8443", "clickhouse.database" => "logister", "clickhouse.username" => "app", "clickhouse.password" => "typed-password" } }

  before do
    admin.update!(application_admin: true)
    sign_in admin
    allow(InstanceConfiguration::Runtime).to receive(:apply!)
  end

  def banner
    Nokogiri::HTML(response.body).at_css(".st-banner")&.text&.squish
  end

  def step(name, **params)
    patch admin_analytics_move_step_path(name), params: params
  end

  # The settings and the check a move that has come this far leaves behind.
  def move_to(step_key)
    values = connection
    values = values.merge("clickhouse.mode" => "dual_write") if step_key.in?(%i[history switch])
    save_settings(:analytics, values)
    record_check("clickhouse", found(ready: step_key != :prepare, complete: step_key == :switch), overrides: { "clickhouse.mode" => "dual_write" })
  end

  def found(ready:, complete:)
    diagnostic(complete, healthy: true, ready: ready, ready_for_reads: complete,
               postgres_events: 1200, clickhouse_events: complete ? 1200 : 900, coverage_gap_count: complete ? 0 : 3)
  end

  it "continues with the first step that isn't done" do
    get admin_analytics_move_path
    expect(response).to redirect_to("/admin/analytics/move/connect")

    move_to(:prepare)
    get admin_analytics_move_path
    expect(response).to redirect_to("/admin/analytics/move/prepare")

    move_to(:switch)
    get admin_analytics_move_path
    expect(response).to redirect_to("/admin/analytics/move/switch")
  end

  it "does not open a step before the ones in front of it are done" do
    %w[prepare copy history switch].each do |name|
      get admin_analytics_move_step_path(name)
      expect(response).to redirect_to("/admin/analytics/move")
      step(name)
      expect(response).to redirect_to("/admin/analytics/move")
    end
    get admin_analytics_move_step_path("done")
    expect(response).to redirect_to("/admin/analytics/move")
    expect(InstanceSetting.count).to eq(0)
  end

  it "shows the five tasks, how many are done and the next one" do
    move_to(:history)
    get admin_settings_page_path("analytics")

    expect(page_text).to include("3 of 5 done", "Connect ClickHouse", "Prepare the tables", "Copy new events", "Copy the history and check it", "Switch dashboards to ClickHouse")
    current = Nokogiri::HTML(response.body).at_css("[aria-current='step']")
    expect(current.at_css("a")["href"]).to eq("/admin/analytics/move/history")
  end

  it "checks and prepares ClickHouse while the environment keeps it off, and goes on after that changes" do
    ENV["LOGISTER_CLICKHOUSE_MODE"] = "disabled"
    tried = stub_checks(found(ready: true, complete: false))
    step("connect", settings: connection)
    expect(tried.first).to include("clickhouse.mode" => "dual_write")
    expect(response).to redirect_to("/admin/analytics/move/prepare")

    get admin_analytics_move_path
    expect(response).to redirect_to("/admin/analytics/move/copy")

    ENV["LOGISTER_CLICKHOUSE_MODE"] = "dual_write"
    get admin_analytics_move_path
    expect(response).to redirect_to("/admin/analytics/move/history")
  end

  describe "Connect" do
    it "saves the connection once ClickHouse answers, and uses it for nothing yet" do
      tried = stub_checks(found(ready: false, complete: false))

      step("connect", settings: connection)

      expect(tried.first).to include("clickhouse.url" => "https://clickhouse.example.com:8443", "clickhouse.password" => "typed-password")
      expect(response).to redirect_to("/admin/analytics/move/prepare")
      expect(InstanceConfiguration.value("clickhouse.password")).to eq("typed-password")
      expect(InstanceConfiguration.value("clickhouse.mode")).to eq("disabled")
    end

    it "saves nothing when ClickHouse doesn't answer, and keeps what was typed" do
      stub_checks(diagnostic(false, error_class: "Errno::ECONNREFUSED"))

      step("connect", settings: connection)

      expect(response).to have_http_status(:unprocessable_content)
      expect(banner).to include("Logister couldn’t connect to ClickHouse", "Check that it is running and that its address, account and password are right.", "Nothing was saved.")
      expect(InstanceSetting.count).to eq(0)
      expect(response.body).to include("https://clickhouse.example.com:8443")
      expect(response.body).not_to include("typed-password")
    end

    {
      "no address" => [ { "clickhouse.url" => "" }, "Type the address of your ClickHouse, starting with https://." ],
      "an address that is none" => [ { "clickhouse.url" => "clickhouse" }, "Type a web address that starts with https:// or http://." ],
      "a password over plain http" => [ { "clickhouse.url" => "http://clickhouse.example.com:8123" }, "Over http:// the password would travel unprotected." ]
    }.each do |case_name, (values, words)|
      it "refuses #{case_name}" do
        expect(InstanceConfiguration::Diagnostics).not_to receive(:call)
        step("connect", settings: connection.merge(values))

        expect(response).to have_http_status(:unprocessable_content)
        expect(Nokogiri::HTML(response.body).at_css("#setting_clickhouse_url_field_error").text.squish).to include(words)
      end
    end
  end

  describe "Prepare tables" do
    before { move_to(:prepare) }

    it "creates the tables and checks them" do
      expect(Logister::ClickhouseSchemaRepairer).to receive(:call).with(client: an_object_having_attributes(enabled?: true))
        .and_return({ loaded_statements: 8, repaired_columns: [], rebuilt_views: [], schema: { ready: true } })
      stub_checks(found(ready: true, complete: false))

      step("prepare")

      expect(response).to redirect_to("/admin/analytics/move/copy")
      expect(InstanceSettingChange.where(action: "schema_repaired").last.actor).to eq(admin)
    end

    it "says what to check when the tables can't be created" do
      allow(Logister::ClickhouseSchemaRepairer).to receive(:call).and_raise(StandardError, "Code: 497. account app may not")

      step("prepare")

      expect(response).to have_http_status(:unprocessable_content)
      expect(banner).to include("The tables aren’t ready", "that the account may create tables", "The connection is still saved, and dashboards didn’t change.")
      expect(response.body).not_to include("Code: 497")
    end
  end

  describe "Copy new events" do
    before { move_to(:copy) }

    it "says what changes, then starts the copy" do
      get admin_analytics_move_step_path("copy")
      expect(page_text).to include("Workers send a copy of each new event to ClickHouse.", "dashboards read from it", "A restart of the web and worker processes.")

      step("copy")
      expect(response).to redirect_to("/admin/analytics/move/history")
      expect(InstanceConfiguration.value("clickhouse.mode")).to eq("dual_write")
    end

    it "only says what to set when the environment decides" do
      ENV["LOGISTER_CLICKHOUSE_MODE"] = "disabled"

      step("copy")

      expect(response).to have_http_status(:unprocessable_content)
      expect(banner).to include("Your deploy decides this one", "LOGISTER_CLICKHOUSE_MODE is set in the environment", "Set it to dual_write and restart.")
      expect(InstanceSetting.where(key: "clickhouse.mode")).to be_empty
    end
  end

  describe "Check history" do
    before { move_to(:history) }

    it "says how much of the last day is there and gives the commands" do
      get admin_analytics_move_step_path("history")

      expect(page_text).to include("Last day: 900 of 1,200 events are in ClickHouse", "3 hours still missing events", "Not ready for dashboards yet",
                                   "logister:clickhouse:events:backfill", "logister:clickhouse:spans:backfill")
    end

    it "stays on the step while events are missing" do
      stub_checks(found(ready: true, complete: false))
      step("history")

      expect(response).to have_http_status(:unprocessable_content)
      expect(banner).to include("ClickHouse isn’t complete yet", "Copy the history, then check again.", "Dashboards still read from PostgreSQL.")
    end

    it "goes on when everything is there" do
      stub_checks(found(ready: true, complete: true))
      step("history")

      expect(response).to redirect_to("/admin/analytics/move/switch")
    end
  end

  describe "Switch" do
    before { move_to(:switch) }

    it "reviews what changes, what stays and that a restart is needed" do
      get admin_analytics_move_step_path("switch")

      expect(page_text).to include("Last day copied: 1,200 of 1,200 events", "PostgreSQL goes on storing events, so you can switch back at any time.",
                                   "Until then dashboards keep reading PostgreSQL.")
      expect(InstanceConfiguration.value("clickhouse.mode")).to eq("dual_write")
    end

    it "switches and finishes" do
      step("switch")

      expect(response).to redirect_to("/admin/analytics/move/done")
      expect(InstanceConfiguration.value("clickhouse.mode")).to eq("read_preferred")
      follow_redirect!
      expect(page_text).to include("Restart to finish the switch", "Restart the web and worker processes now.")

      get admin_analytics_move_step_path("switch")
      expect(response).to redirect_to("/admin/analytics")
    end

    it "goes back to the check when the connection changed after it" do
      save_settings(:analytics, { "clickhouse.database" => "another" })

      step("switch")

      expect(response.location).to include("/admin/analytics/move")
      expect(InstanceConfiguration.value("clickhouse.mode")).to eq("dual_write")
    end

    it "only says what to set when the environment decides, and names what replaces the older variable" do
      ENV["LOGISTER_CLICKHOUSE_MODE"] = "dual_write"
      get admin_analytics_move_step_path("switch")
      expect(banner).to include("Your deploy decides this one", "Set it to read_preferred and restart.")
      expect(response.body).to include("LOGISTER_CLICKHOUSE_MODE=read_preferred")
      expect(Nokogiri::HTML(response.body).css("button[type='submit']").text).not_to include("Switch dashboards")

      step("switch")
      expect(response).to have_http_status(:unprocessable_content)
      expect(InstanceConfiguration.entry("clickhouse.mode").saved_value).to eq("dual_write")

      ENV.delete("LOGISTER_CLICKHOUSE_MODE")
      ENV["LOGISTER_CLICKHOUSE_ENABLED"] = "true"
      get admin_analytics_move_step_path("switch")
      expect(banner).to include("Remove it, set LOGISTER_CLICKHOUSE_MODE to read_preferred and restart.")
    end
  end

  describe "going back" do
    before do
      move_to(:switch)
      step("switch")
    end

    it "asks before either way back, and says what stays" do
      get admin_settings_page_path("analytics")

      expect(Nokogiri::HTML(response.body).at_css("dialog#stop_clickhouse").text.squish).to include(
        "New events are no longer copied to ClickHouse.", "PostgreSQL goes on storing events.", "To use it again you have to copy what it missed."
      )
      expect(Nokogiri::HTML(response.body).at_css("dialog#read_from_postgresql").text.squish).to include("ClickHouse goes on getting a copy of every new event")
    end

    it "sends dashboards back to PostgreSQL and goes on copying" do
      step("switch", direction: "back")

      expect(InstanceConfiguration.value("clickhouse.mode")).to eq("dual_write")
      follow_redirect!
      expect(banner).to include("Dashboards go back to PostgreSQL", "ClickHouse still gets a copy of every new event.")
    end

    it "stops using ClickHouse and keeps its connection" do
      delete admin_analytics_clickhouse_path

      expect(response).to redirect_to("/admin/analytics")
      expect(InstanceConfiguration.value("clickhouse.mode")).to eq("disabled")
      expect(InstanceConfiguration.value("clickhouse.url")).to eq("https://clickhouse.example.com:8443")
      follow_redirect!
      expect(banner).to include("ClickHouse is no longer used", "Restart the web and worker processes")
    end

    it "changes nothing when the environment decides" do
      ENV["LOGISTER_CLICKHOUSE_MODE"] = "read_preferred"

      delete admin_analytics_clickhouse_path

      expect(flash[:alert]).to eq("Nothing changed. Your deploy’s environment sets this with LOGISTER_CLICKHOUSE_MODE. Set it to disabled there and restart.")
      expect(InstanceConfiguration.entry("clickhouse.mode").saved_value).to eq("read_preferred")
    end
  end

  describe "repairing the tables from the page" do
    it "repairs them and records who did" do
      allow(Logister::ClickhouseSchemaRepairer).to receive(:call).and_return({ loaded_statements: 8, repaired_columns: [], rebuilt_views: [], schema: { ready: true } })

      post admin_analytics_tables_path

      expect(response).to redirect_to("/admin/analytics")
      expect(InstanceSettingChange.where(key: "section.clickhouse").last).to have_attributes(action: "schema_repaired", actor: admin)
      follow_redirect!
      expect(banner).to include("The ClickHouse tables are ready", "no event was deleted")
    end

    it "says what to check when it fails" do
      allow(Logister::ClickhouseSchemaRepairer).to receive(:call).and_raise(Errno::ECONNREFUSED)

      post admin_analytics_tables_path

      expect(flash[:alert]).to include("The tables weren’t repaired.", "No setting changed.")
      expect(InstanceSettingChange.where(key: "section.clickhouse").last).to have_attributes(action: "schema_repair_failed")
    end
  end
end
