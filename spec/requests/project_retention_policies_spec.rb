# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Project retention policies", type: :request do
  def document
    Nokogiri::HTML.parse(response.body)
  end

  def group(title)
    document.css(".st-group").find { |node| node.at_css(".st-group-title")&.text == title }
  end

  def rows(title)
    group(title).css(".st-row").map { |row| row.text.squish }
  end

  describe "GET /projects/:uuid/settings?section=data" do
    def setup_archive_center_state(project)
      retention_policy = ProjectRetentionPolicy.for(project: project)
      retention_policy.update!(
        archive_enabled: true,
        archive_before_delete: true,
        last_retention_run_at: Time.current,
        last_archive_run_at: 2.minutes.ago,
        last_retention_result: {
          candidates: {
            hot_events: 7,
            trace_spans: 4,
            closed_error_groups: 0
          },
          deleted: {
            hot_events: 7,
            trace_spans: 0,
            closed_error_groups: 0
          }
        }
      )
      archive_key = "telemetry/ingest_events/project=#{project.uuid}/year=2026/month=06/day=20/archive.jsonl.gz"
      create(
        :telemetry_archive,
        project: project,
        scope: "hot_events",
        before_at: retention_policy.last_retention_run_at - retention_policy.hot_retention_days.days,
        rows: 7,
        bytes: 2.kilobytes,
        objects: [
          {
            "key" => archive_key,
            "rows" => 7,
            "bytes" => 2.kilobytes
          }
        ],
        created_at: 2.minutes.ago
      )
      create(
        :telemetry_archive,
        project: project,
        record_type: "trace_spans",
        scope: "trace_spans",
        status: "failed",
        before_at: retention_policy.last_retention_run_at - retention_policy.trace_retention_days.days,
        rows: 0,
        bytes: 0,
        objects: [],
        error_message: "Logister::TelemetryArchiveExporter::Error: storage unavailable",
        created_at: 1.minute.ago
      )

      archive_key
    end

    it "says how long data stays, when cleanup runs and what needs a look" do
      project = projects(:one)
      setup_archive_center_state(project)
      sign_in users(:one)

      get settings_data_project_path(project)

      expect(response).to have_http_status(:success)
      expect(document.at_css("#data_sentence").text.squish).to match(/\AEvents and traces are kept for 30 days, then archived and removed\. The last cleanup ran .+\. The next runs .+\.\z/)
      expect(document.at_css("#data_health").text).to eq("Needs a look")
      banner = document.at_css("#data_notice .st-banner")
      expect(banner.text.squish).to include("The last archive failed", "The data it covered stays until an archive succeeds.")
      expect(banner.at_css("a")["href"]).to eq(settings_data_archives_project_path(project))
      expect(rows("Archives")).to include(
        a_string_including("Browse archived data", "1 archive · 7 rows"),
        a_string_including("Last archive", "Activity events, 7 rows, 2 KB"),
        a_string_including("Last failure", "storage unavailable")
      )
      expect(group("Archives").css("a").map { |link| link["href"] }).to eq(
        [ archives_project_path(project), settings_data_coverage_project_path(project), settings_data_archives_project_path(project) ]
      )
    end

    it "shows one row for each kind of data, with its period" do
      project = projects(:one)
      ProjectRetentionPolicy.for(project: project).update!(hot_retention_days: 60, trace_retention_days: 90, error_retention_days: nil, archive_enabled: true, archive_before_delete: true)
      sign_in users(:one)

      get settings_data_project_path(project)

      expect(document.at_css("#data_sentence").text).to start_with("Events are kept for 60 days and traces for 90 days, then archived and removed.")
      expect(rows("How long data is kept")).to match([
        a_string_matching(/\AEvents .*60 days\z/), a_string_matching(/\ATraces .*90 days\z/), a_string_matching(/\AClosed errors .*Forever\z/)
      ])
      expect(group("How long data is kept").css("a").map { |link| link["href"] }).to eq(%w[events traces errors].map { |kind| settings_data_period_project_path(project, kind) })
      expect(document.at_css("#data_health").text).to eq("On track")
      expect(document.at_css("#data_notice .st-banner")).to be_nil
    end

    it "shows the running cleanup with its progress and its last error" do
      project = projects(:one)
      policy = ProjectRetentionPolicy.for(project: project)
      policy.update!(archive_enabled: true, archive_before_delete: true)
      create(:project_retention_run, project: project, status: "retrying", phase: "uploading", current_scope: "trace_spans", dry_run: false,
             objects_completed: 3, objects_total: 5, rows_completed: 1_200, rows_total: 5_000, heartbeat_at: 2.minutes.ago,
             last_error_class: "Timeout::Error", last_error_message: "archive storage did not answer")
      sign_in users(:one)

      get settings_data_project_path(project)

      expect(rows("Cleanup running now")).to match([
        a_string_including("Trace spans · last sign of life 2 minutes ago", "Retrying"), "Files written 3 of 5", "Rows archived 1,200 of 5,000",
        a_string_including("Last error", "Timeout::Error: archive storage did not answer")
      ])
      expect(document.at_css("#data_notice").text).to include("The cleanup hit a problem and is trying again")
    end

    it "sends the addresses of the old tabs to their own pages" do
      project = projects(:one)
      sign_in users(:one)

      get settings_data_project_path(project, archive_path: "coverage")
      expect(response).to redirect_to(settings_data_coverage_project_path(project))
      get settings_data_project_path(project, archive_path: "catalog", archive_scope: "trace_spans", archive_status: "failed")
      expect(response).to redirect_to(settings_data_archives_project_path(project, archive_scope: "trace_spans", archive_status: "failed"))
    end

    it "shows coverage details on their own page" do
      project = projects(:one)
      setup_archive_center_state(project)
      sign_in users(:one)

      get settings_data_coverage_project_path(project)

      expect(response).to have_http_status(:success)
      expect(response.body).to include("Coverage by data type")
      expect(response.body).to include("Activity events")
      expect(response.body).to include("Trace spans")
      expect(response.body).to include("Closed error groups")
      expect(response.body).to include("Runs")
    end

    it "shows object keys, sizes, and failure details on the archive runs page" do
      project = projects(:one)
      archive_key = setup_archive_center_state(project)
      sign_in users(:one)

      get settings_data_archives_project_path(project)

      expect(response).to have_http_status(:success)
      expect(response.body).to include("Archive catalog")
      expect(response.body).to include("1 object")
      expect(response.body).to include("2 KB")
      expect(response.body).to include(archive_key)
      expect(response.body).to include("Failed")
      expect(response.body).to include("storage unavailable")
    end

    it "searches hot telemetry and candidate archive runs outside settings" do
      project = projects(:one)
      setup_archive_center_state(project)
      event = create(
        :ingest_event,
        :log,
        project: project,
        api_key: api_keys(:one),
        message: "Checkout rollback marker",
        context: { "request_id" => "req-archive-1", "environment" => "production" }
      )
      create(
        :trace_span,
        project: project,
        api_key: api_keys(:one),
        trace_id: "trace-archive-1",
        name: "GET /checkout",
        context: { "request_id" => "req-archive-1", "environment" => "production" }
      )
      sign_in users(:one)

      get archives_project_path(
        project,
        archive_search: {
          q: "Checkout",
          request_id: "req-archive-1"
        }
      )

      expect(response).to have_http_status(:success)
      expect(response.body).to include("Search telemetry and archives")
      expect(response.body).to include("Hot event matches")
      expect(response.body).to include("Hot span matches")
      expect(response.body).to include("Candidate archive runs")
      expect(response.body).to include(event.message)
      expect(response.body).to include("GET /checkout")
      expect(response.body).to include("Archive settings")
      expect(response.body).to include(settings_data_project_path(project))
    end

    it "redirects the former settings search path to Archive search" do
      project = projects(:one)
      sign_in users(:one)

      get settings_data_project_path(project, archive_path: "search_archives")

      expect(response).to redirect_to(archives_project_path(project))
    end

    it "lets project viewers search archives without exposing archive settings" do
      project = projects(:one)
      sign_in users(:two)

      get archives_project_path(project)

      expect(response).to have_http_status(:success)
      expect(response.body).to include("Search telemetry and archives")
      expect(response.body).not_to include("Archive settings")
    end
  end

  describe "PATCH /projects/:uuid/retention_policy" do
    it "updates an owned project's retention policy" do
      project = projects(:one)
      sign_in users(:one)

      patch project_retention_policy_path(project), params: {
        project_retention_policy: {
          hot_retention_days: "60",
          trace_retention_days: "90",
          error_retention_days: "",
          archive_enabled: "1",
          archive_before_delete: "0"
        }
      }

      expect(response).to redirect_to(settings_data_project_path(project))
      policy = ProjectRetentionPolicy.find_by!(project: project)
      expect(policy.hot_retention_days).to eq(60)
      expect(policy.trace_retention_days).to eq(90)
      expect(policy.error_retention_days).to be_nil
      expect(policy.archive_enabled).to be true
      expect(policy.archive_before_delete).to be false
    end

    it "refuses a combination that cannot work, and says nothing was saved" do
      project = projects(:one)
      sign_in users(:one)

      patch project_retention_policy_path(project), params: {
        project_retention_policy: {
          hot_retention_days: "14",
          trace_retention_days: "30",
          archive_enabled: "0",
          archive_before_delete: "1"
        }
      }

      expect(response).to redirect_to(settings_data_project_path(project))
      expect(flash[:alert]).to include("Nothing was saved.", "requires Archive retained data to be enabled")
      expect(ProjectRetentionPolicy.for(project: project).hot_retention_days).to eq(30)
    end

    it "allows project admins to update retention settings" do
      project_memberships(:one).update!(role: :admin)
      sign_in users(:two)

      patch project_retention_policy_path(projects(:one)), params: {
        project_retention_policy: {
          hot_retention_days: "7",
          trace_retention_days: "7"
        }
      }

      expect(response).to redirect_to(settings_data_project_path(projects(:one)))
    end

    it "does not allow viewers to update retention settings" do
      sign_in users(:two)

      patch project_retention_policy_path(projects(:one)), params: {
        project_retention_policy: {
          hot_retention_days: "7",
          trace_retention_days: "7"
        }
      }

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "the two archive switches" do
    let(:project) { projects(:one) }
    let(:policy) { ProjectRetentionPolicy.for(project: project) }

    before { sign_in users(:one) }

    def flip(name, value, as: :turbo_stream)
      patch project_retention_policy_path(project), params: { project_retention_policy: { name => value } }, as: as
    end

    it "says plainly that nothing is archived while only the first is on" do
      policy.update!(archive_enabled: false, archive_before_delete: false)

      flip(:archive_enabled, "1")

      expect(policy.reload).to have_attributes(archive_enabled: true, archive_before_delete: false)
      expect(response.body).to include("archive_enabled_status", "Nothing is archived right now", "then removed without a copy")
      expect(response.body).to match(/<turbo-stream action="replace" target="archive_before_delete">/)
    end

    it "saves the second, after which cleanup archives first" do
      policy.update!(archive_enabled: true, archive_before_delete: false)

      flip(:archive_before_delete, "1")

      expect(policy.reload).to be_archive_before_delete
      expect(response.body).to include("archive_before_delete_status", "The next cleanup archives first", "then archived and removed")
    end

    it "turns both off with the first, and says so" do
      policy.update!(archive_enabled: true, archive_before_delete: true)

      flip(:archive_enabled, "0")

      expect(policy.reload).to have_attributes(archive_enabled: false, archive_before_delete: false)
      expect(response.body).to include("Both are off, so old data is removed without a copy")
    end

    it "refuses the second while the first is off" do
      policy.update!(archive_enabled: false, archive_before_delete: false)

      flip(:archive_before_delete, "1")

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Not turned on. Turn on “Archive old data” first.")
      expect(policy.reload).not_to be_archive_before_delete

      get settings_data_project_path(project)
      expect(document.at_css("#archive_before_delete_switch")["disabled"]).to be_present
    end

    it "goes back to the page without Turbo" do
      policy.update!(archive_enabled: true, archive_before_delete: true)

      flip(:archive_before_delete, "0", as: nil)

      expect(response).to redirect_to(settings_data_project_path(project))
      expect(policy.reload).not_to be_archive_before_delete
    end
  end

  describe "changing how long something is kept" do
    let(:project) { projects(:one) }
    let(:policy) { ProjectRetentionPolicy.for(project: project) }

    before do
      sign_in users(:one)
      policy.update!(hot_retention_days: 30, trace_retention_days: 30, error_retention_days: nil, archive_enabled: true, archive_before_delete: true)
      project.ingest_events.delete_all
      create_list(:ingest_event, 2, :log, project: project, occurred_at: 20.days.ago)
      create(:ingest_event, :log, project: project, occurred_at: 2.days.ago)
    end

    def save(kind, attribute, days, shown: days)
      patch project_retention_policy_path(project), params: { kind: kind, cost_shown_for: shown, project_retention_policy: { attribute => days } }
    end

    it "asks one question for each kind, with today's period picked" do
      {
        "events" => [ "How long should events be kept?", "period_30" ],
        "traces" => [ "How long should traces be kept?", "period_30" ],
        "errors" => [ "How long should closed errors be kept?", "period_forever" ]
      }.each do |kind, (question, checked)|
        get settings_data_period_project_path(project, kind)

        expect(document.at_css("h1").text).to eq(question)
        expect(document.at_css("input[type='radio'][checked]")["id"]).to eq(checked)
        expect(document.at_css(".st-task-exit")["href"]).to eq(settings_data_project_path(project))
      end
      expect(document.at_css("#period_forever")["value"]).to eq("")
      get settings_data_period_project_path(project, "events")
      expect(document.at_css("#period_forever")).to be_nil
    end

    it "keeps an unusual period as a choice" do
      policy.update!(hot_retention_days: 45)

      get settings_data_period_project_path(project, "events")

      expect(document.css("input[type='radio']").map { |radio| radio["value"] }).to eq(%w[7 14 30 45 60 90 180 365])
      expect(document.at_css("#period_45")["checked"]).to be_present
    end

    it "shows what a shorter period removes, and whether a copy is kept" do
      get settings_data_period_project_path(project, "events", days: 14)

      cost = document.at_css("turbo-frame#retention_cost")
      expect(cost.text.squish).to include("Shortening to 14 days removes about 2 events at the next cleanup", "They are archived first, so you can still find them in Explore › Archives.", "The next cleanup starts")
      expect(cost.at_css("input[name='cost_shown_for']")["value"]).to eq("14")

      policy.update!(archive_before_delete: false)
      get settings_data_period_project_path(project, "events", days: 14)
      expect(document.at_css("#retention_cost").text).to include("They are removed without a copy and can’t be brought back.")
    end

    it "says a longer period removes nothing extra, and an equal one changes nothing" do
      get settings_data_period_project_path(project, "events", days: 60)
      expect(document.at_css("#retention_cost").text.squish).to include("Keeping events for 60 days removes nothing extra", "What was already removed doesn’t come back.")

      get settings_data_period_project_path(project, "events")
      expect(document.at_css("#retention_cost").text).to include("This is how long events are kept now")

      get settings_data_period_project_path(project, "traces", days: 7)
      expect(document.at_css("#retention_cost").text).to include("Shortening to 7 days removes nothing at the next cleanup")
    end

    it "saves a period whose cost was shown, and says what the next cleanup does" do
      save("events", :hot_retention_days, "14")

      expect(policy.reload.hot_retention_days).to eq(14)
      expect(response).to redirect_to(settings_data_project_path(project))
      expect(flash[:settings_banner]).to eq("title" => "Events are now kept for 14 days", "detail" => "The next nightly cleanup removes what is older, after archiving it.")
    end

    it "does not save a shorter period before its cost was shown" do
      save("events", :hot_retention_days, "14", shown: "30")

      expect(response).to have_http_status(:unprocessable_content)
      expect(document.at_css(".st-banner[role]").text.squish).to include("Not saved yet", "Check below what this removes.")
      expect(document.at_css("#retention_cost").text).to include("removes about 2 events")
      expect(document.at_css("#period_14")["checked"]).to be_present
      expect(policy.reload.hot_retention_days).to eq(30)
    end

    it "saves a longer period, and forever for closed errors, at once" do
      save("traces", :trace_retention_days, "90", shown: "")
      expect(policy.reload.trace_retention_days).to eq(90)

      policy.update!(error_retention_days: 30)
      save("errors", :error_retention_days, "", shown: "30")
      expect(policy.reload.error_retention_days).to be_nil
      expect(flash[:settings_banner]["title"]).to eq("Closed errors are now kept forever")
    end

    it "refuses a period that is not one" do
      [ "0", "soon", "99999", "" ].each do |days|
        save("events", :hot_retention_days, days)

        expect(response).to have_http_status(:unprocessable_content)
        expect(document.at_css(".st-banner").text.squish).to include("Nothing was saved", "Pick one of the periods below")
      end
      expect(policy.reload.hot_retention_days).to eq(30)
    end

    it "changes only the kind it is about" do
      patch project_retention_policy_path(project), params: { kind: "events", cost_shown_for: "14", project_retention_policy: { hot_retention_days: "14", trace_retention_days: "7", archive_enabled: "0" } }

      expect(policy.reload).to have_attributes(hot_retention_days: 14, trace_retention_days: 30, archive_enabled: true)
    end

    it "is not found for another kind, or for a member" do
      get settings_data_period_project_path(project, "secrets")
      expect(response).to have_http_status(:not_found)

      [ settings_data_project_path(project), settings_data_period_project_path(project, "events"), settings_data_coverage_project_path(project), settings_data_archives_project_path(project) ].each do |path|
        sign_in users(:two)
        get path
        expect(response).to have_http_status(:not_found), path
      end
    end
  end
end
