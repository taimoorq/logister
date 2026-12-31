# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Project notification preferences", type: :request do
  def document
    Nokogiri::HTML.parse(response.body)
  end

  def group(title)
    document.css(".st-group").find { |node| node.at_css(".st-group-title")&.text == title }
  end

  describe "PATCH /projects/:uuid/notification_preference" do
    it "updates the current user's project email settings" do
      sign_in users(:one)

      patch project_notification_preference_path(projects(:one)), params: {
        project_notification_preference: {
          first_occurrence_enabled: "0",
          regression_enabled: "1",
          frequent_error_enabled: "1",
          frequent_error_threshold_count: "50",
          frequent_error_window_minutes: "30",
          milestone_alerts_enabled: "1",
          workflow_mode: "all_project",
          monitor_alerts_enabled: "0",
          project_spike_enabled: "1",
          project_spike_threshold_count: "250",
          project_spike_window_minutes: "15",
          performance_alerts_enabled: "1",
          performance_p95_threshold_ms: "1500",
          release_notifications_enabled: "1",
          usage_notifications_enabled: "0",
          retention_notifications_enabled: "1",
          environment_filter: "production",
          severity_filter: "error",
          status_filter: "all",
          immediate_email_limit_per_hour: "5",
          quiet_hours_enabled: "1",
          quiet_hours_start: "21",
          quiet_hours_end: "6",
          digest_frequency: "weekly",
          digest_send_hour: "14",
          time_zone: "Eastern Time (US & Canada)"
        }
      }

      expect(response).to redirect_to(settings_notifications_project_path(projects(:one)))
      preference = ProjectNotificationPreference.find_by!(project: projects(:one), user: users(:one))
      expect(preference.first_occurrence_enabled).to be false
      expect(preference.regression_enabled).to be true
      expect(preference.frequent_error_enabled).to be true
      expect(preference.frequent_error_threshold_count).to eq(50)
      expect(preference.frequent_error_window_minutes).to eq(30)
      expect(preference.milestone_alerts_enabled).to be true
      expect(preference.workflow_mode).to eq("all_project")
      expect(preference.monitor_alerts_enabled).to be false
      expect(preference.project_spike_enabled).to be true
      expect(preference.project_spike_threshold_count).to eq(250)
      expect(preference.performance_alerts_enabled).to be true
      expect(preference.performance_p95_threshold_ms).to eq(1500)
      expect(preference.release_notifications_enabled).to be true
      expect(preference.usage_notifications_enabled).to be false
      expect(preference.retention_notifications_enabled).to be true
      expect(preference.environment_filter).to eq("production")
      expect(preference.severity_filter).to eq("error")
      expect(preference.status_filter).to eq("all")
      expect(preference.immediate_email_limit_per_hour).to eq(5)
      expect(preference.quiet_hours_enabled).to be true
      expect(preference.quiet_hours_start).to eq(21)
      expect(preference.quiet_hours_end).to eq(6)
      expect(preference.digest_frequency).to eq("weekly")
      expect(preference.digest_send_hour).to eq(14)
      expect(preference.time_zone).to eq("Eastern Time (US & Canada)")
    end

    it "does not load GitHub integration state for the notifications tab" do
      sign_in users(:one)

      expect(ProjectGithubIntegrationState).not_to receive(:new)

      get settings_notifications_project_path(projects(:one))

      expect(response).to have_http_status(:success)
    end
  end

  describe "My notifications" do
    let(:owner) { users(:one) }
    let(:project) { create(:project, :ruby, user: owner, name: "Harbor API") }
    let(:preference) { ProjectNotificationPreference.for(user: owner, project: project) }

    before { sign_in owner }

    it "says in one sentence where email goes and what about" do
      preference.unsubscribe_from_project_email!
      preference.update!(first_occurrence_enabled: true, regression_enabled: true, workflow_mode: "assigned_to_me", digest_frequency: "weekly", digest_send_hour: 9,
                         quiet_hours_enabled: true, quiet_hours_start: 22, quiet_hours_end: 7)

      get settings_notifications_project_path(project)

      expect(document.at_css("h1").text).to eq("My notifications")
      expect(document.at_css("#notification_sentence").text).to eq(
        "Email goes to #{owner.email}. You hear at once about new and reopened errors and issues assigned to you, get a summary on Mondays at 09:00, and nothing at once between 22:00 and 07:00."
      )
    end

    it "does not promise email that a limit of zero or switched off alerts would stop" do
      preference.unsubscribe_from_project_email!
      get settings_notifications_project_path(project)
      expect(document.at_css("#notification_sentence").text).to include("Every email about Harbor API is off for you.")

      preference.update!(first_occurrence_enabled: true, digest_frequency: "daily", digest_send_hour: 8, immediate_email_limit_per_hour: 0)
      get settings_notifications_project_path(project)
      expect(document.at_css("#notification_sentence").text).to eq("Email goes to #{owner.email}. You get a summary every day at 08:00.")
    end

    it "groups every switch by what happened, and opens the rest from its row" do
      get settings_notifications_project_path(project)

      expect(document.css(".st-group-title").map(&:text)).to eq([ "Errors", "Project health", "Assigned work", "Which issues", "Summary and quiet time", "Project operations" ])
      switches = document.css("input[role='switch']").map { |field| field["name"][/\[(.+)\]/, 1] }
      expect(switches).to eq(%w[
        first_occurrence_enabled regression_enabled milestone_alerts_enabled frequent_error_enabled project_spike_enabled performance_alerts_enabled
        monitor_alerts_enabled quiet_hours_enabled release_notifications_enabled usage_notifications_enabled retention_notifications_enabled
      ])
      links = document.css("a").map { |link| link["href"] }
      ProjectNotificationsHelper::RULES.each { |rule| expect(links).to include(settings_notifications_rule_project_path(project, rule.key)), rule.key }
      expect(group("Project operations").text).to include("Everyone else on Harbor API chooses their own.")
    end

    it "keeps every field someone can set reachable, on some page" do
      ios = create(:project, :ios, user: owner)
      paths = [ settings_notifications_project_path(ios), *ProjectNotificationsHelper::RULES.map { |rule| settings_notifications_rule_project_path(ios, rule.key) } ]
      fields = paths.flat_map do |path|
        get path
        document.css("[name^='project_notification_preference[']").map { |field| field["name"][/\[(.+)\]/, 1] }
      end

      settable = ProjectNotificationPreference.column_names - %w[id uuid project_id user_id created_at updated_at last_digest_sent_at send_empty_digest]
      expect(settable - fields.uniq).to be_empty
    end

    it "saves a switch at once, in its row and in the sentence" do
      preference.unsubscribe_from_project_email!

      patch project_notification_preference_path(project), params: { project_notification_preference: { regression_enabled: "1" } }, as: :turbo_stream

      expect(preference.reload.regression_enabled).to be true
      expect(response.body).to include('target="reopened_error_status"', 'target="notification_sentence"', "You hear at once about reopened errors.")
    end

    it "saves the list choice at once, and goes back to the page without Turbo" do
      patch project_notification_preference_path(project), params: { project_notification_preference: { workflow_mode: "all_project" } }

      expect(response).to redirect_to(settings_notifications_project_path(project))
      expect(preference.reload.workflow_mode).to eq("all_project")
    end

    it "refuses mobile signals on a project that is not a mobile app, in the row" do
      patch project_notification_preference_path(project), params: { project_notification_preference: { mobile_health_notifications_enabled: "1" } }, as: :turbo_stream

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("mobile_health_status", "Not saved.", "available only for Android and iOS projects")
      expect(preference.reload.mobile_health_notifications_enabled).to be false
    end

    it "shows and saves mobile signals on a mobile project" do
      android = create(:project, :android, user: owner)

      get settings_notifications_project_path(android)
      expect(group("Project health").text).to include("Mobile data", "Data stops arriving, or a build’s mapping or symbols are missing")

      patch project_notification_preference_path(android), params: { project_notification_preference: { mobile_health_notifications_enabled: "1" } }
      expect(ProjectNotificationPreference.for(user: owner, project: android).mobile_health_notifications_enabled).to be true
    end

    it "opens each rule with its saved values as a draft" do
      ProjectNotificationsHelper::RULES.each do |rule|
        get settings_notifications_rule_project_path(project, rule.key)

        expect(response).to have_http_status(:ok), rule.key
        expect(document.at_css("h1").text).to eq(rule.title)
        form = document.at_css("form#notification_rule")
        expect(form["data-controller"]).to eq("draft")
        expect(form.css("[name^='project_notification_preference[']").map { |field| field["name"][/\[(.+)\]/, 1].to_sym }).to eq(rule.fields)
        expect(form.at_css("[role='switch']")).to be_nil
      end
    end

    it "saves a rule, then shows it in the row it came from" do
      patch project_notification_preference_path(project), params: { rule: "noisy-error", project_notification_preference: { frequent_error_threshold_count: "50", frequent_error_window_minutes: "30" } }

      expect(response).to redirect_to(settings_notifications_project_path(project))
      follow_redirect!
      expect(document.at_css(".st-banner").text.squish).to include("Noisy error is saved", "50 events or more in 30 minutes.")
      expect(document.at_css("#noisy_error").text.squish).to include("50 events or more in 30 minutes · Change")
    end

    it "says when a saved rule counts only once its switch is on" do
      preference.update!(project_spike_enabled: false)

      patch project_notification_preference_path(project), params: { rule: "error-spike", project_notification_preference: { project_spike_threshold_count: "250", project_spike_window_minutes: "15" } }

      expect(flash[:settings_banner]["detail"]).to eq("250 errors or more across the project in 15 minutes. Error spike is off, so this counts once you turn it on.")
    end

    it "keeps what was typed when a rule is refused, for each kind of rule" do
      {
        "noisy-error" => { frequent_error_threshold_count: "0" },
        "error-spike" => { project_spike_window_minutes: "0" },
        "slow-requests" => { performance_p95_threshold_ms: "2000000" },
        "limit" => { immediate_email_limit_per_hour: "1001" },
        "quiet-hours" => { quiet_hours_start: "24" },
        "summary" => { time_zone: "Mars/Olympus" }
      }.each do |rule, values|
        patch project_notification_preference_path(project), params: { rule: rule, project_notification_preference: values }

        expect(response).to have_http_status(:unprocessable_content), rule
        expect(document.at_css(".st-banner[role='alert']").text.squish).to include("Your changes weren’t saved", "Fix that, then save again.")
      end
      expect(document.at_css("form#notification_rule")["data-draft-dirty-value"]).to eq("true")
    end

    it "changes only the fields of the rule it is about" do
      patch project_notification_preference_path(project), params: { rule: "limit", project_notification_preference: { immediate_email_limit_per_hour: "3", first_occurrence_enabled: "0", mobile_build_filter: "9" } }

      expect(preference.reload).to have_attributes(immediate_email_limit_per_hour: 3, first_occurrence_enabled: true, mobile_build_filter: "all")
    end

    it "matches everything where a field is left empty, and names what it matches" do
      create(:ingest_event, project: project, context: { environment: "prod-eu" })
      get settings_notifications_rule_project_path(project, "matches")
      expect(document.css("datalist#rule_environment_filter_known option").map { |option| option["value"] }).to include("prod-eu")
      expect(document.at_css("#rule_severity_filter")["value"]).to be_nil

      patch project_notification_preference_path(project), params: { rule: "matches", project_notification_preference: { environment_filter: "production", severity_filter: "", status_filter: "all" } }

      expect(preference.reload).to have_attributes(environment_filter: "production", severity_filter: "all", status_filter: "all")
      get settings_notifications_project_path(project)
      expect(group("Which issues").text.squish).to include("Only when it matches", "production")
    end

    it "adds the mobile details and late events on mobile projects only" do
      ios = create(:project, :ios, user: owner)
      get settings_notifications_rule_project_path(project, "matches")
      expect(document.text).not_to include("Mobile evidence")
      get settings_notifications_rule_project_path(ios, "matches")
      expect(document.text).to include("Mobile evidence", "Late events never count towards a spike.")

      patch project_notification_preference_path(ios), params: {
        rule: "matches",
        project_notification_preference: {
          mobile_source_filter: "metrickit", mobile_diagnostic_kind_filter: "hang", mobile_build_filter: "42",
          mobile_channel_filter: "TestFlight", mobile_artifact_state_filter: "artifact_matched", late_arrival_policy: "exact_time_only"
        }
      }

      expect(ProjectNotificationPreference.for(user: owner, project: ios)).to have_attributes(
        mobile_source_filter: "metrickit", mobile_diagnostic_kind_filter: "hang", mobile_build_filter: "42",
        mobile_channel_filter: "TestFlight", mobile_artifact_state_filter: "artifact_matched", late_arrival_policy: "exact_time_only"
      )
      get settings_notifications_project_path(ios)
      expect(group("Which issues").text.squish).to include("unresolved · 5 mobile details · no late events")
    end

    it "is every member's own page, and not found for an unknown rule or an outsider" do
      create(:project_membership, project: project, user: users(:two))
      sign_in users(:two)
      get settings_notifications_rule_project_path(project, "limit")
      expect(response).to have_http_status(:ok)
      patch project_notification_preference_path(project), params: { rule: "limit", project_notification_preference: { immediate_email_limit_per_hour: "2" } }
      expect(ProjectNotificationPreference.for(user: users(:two), project: project).immediate_email_limit_per_hour).to eq(2)
      expect(preference.reload.immediate_email_limit_per_hour).not_to eq(2)

      get settings_notifications_rule_project_path(project, "everything")
      expect(response).to have_http_status(:not_found)
      sign_in create(:user)
      get settings_notifications_rule_project_path(project, "limit")
      expect(response).to have_http_status(:not_found)
    end
  end

  describe "GET /notification_preferences/unsubscribe/:token" do
    it "asks for confirmation without changing anything" do
      preference = create(:project_notification_preference, :daily)
      token = preference.unsubscribe_token

      get unsubscribe_notification_preferences_path(token: token)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Stop email notifications?", preference.project.name)
      expect(response.body).to include(%(action="#{unsubscribe_notification_preferences_path(token: token)}"))
      expect(preference.reload.first_occurrence_enabled).to be true
      expect(preference.digest_frequency).to eq("daily")
    end

    it "explains an invalid link" do
      get unsubscribe_notification_preferences_path(token: "not-a-token")

      expect(response).to have_http_status(:not_found)
      expect(response.body).to include("This unsubscribe link is no longer valid")
    end
  end

  describe "POST /notification_preferences/unsubscribe/:token" do
    it "disables project email notifications without requiring a signed-in user" do
      preference = create(:project_notification_preference, :daily)

      post unsubscribe_notification_preferences_path(token: preference.unsubscribe_token)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("You're unsubscribed")
      expect(preference.reload.first_occurrence_enabled).to be false
      expect(preference.regression_enabled).to be false
      expect(preference.monitor_alerts_enabled).to be false
      expect(preference.digest_frequency).to eq("none")
    end

    it "accepts an RFC 8058 one-click POST without a CSRF token even when forgery protection is on" do
      preference = create(:project_notification_preference, :daily)
      allow_any_instance_of(ActionController::Base).to receive(:protect_against_forgery?).and_return(true)

      post unsubscribe_notification_preferences_path(token: preference.unsubscribe_token),
           params: "List-Unsubscribe=One-Click",
           headers: { "CONTENT_TYPE" => "application/x-www-form-urlencoded" }

      expect(response).to have_http_status(:ok)
      expect(preference.reload.digest_frequency).to eq("none")
    end

    it "keeps working for links sent before tokens expired" do
      preference = create(:project_notification_preference, :daily)
      legacy_token = preference.signed_id(purpose: :notification_unsubscribe)

      travel 1.year do
        post unsubscribe_notification_preferences_path(token: legacy_token)
      end

      expect(response).to have_http_status(:ok)
      expect(preference.reload.digest_frequency).to eq("none")
    end

    it "rejects a new link after 60 days without changing anything" do
      preference = create(:project_notification_preference, :daily)
      token = preference.unsubscribe_token

      travel 61.days do
        post unsubscribe_notification_preferences_path(token: token)
      end

      expect(response).to have_http_status(:not_found)
      expect(response.body).to include("This unsubscribe link is no longer valid")
      expect(preference.reload.digest_frequency).to eq("daily")
    end

    it "does not unsubscribe with a token minted for another purpose" do
      preference = create(:project_notification_preference, :daily)

      post unsubscribe_notification_preferences_path(token: preference.signed_id(purpose: :something_else))

      expect(response).to have_http_status(:not_found)
      expect(preference.reload.digest_frequency).to eq("daily")
    end
  end
end
