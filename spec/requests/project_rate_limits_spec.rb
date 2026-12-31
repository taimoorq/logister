# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Project rate limits", type: :request do
  around do |example|
    original = ENV["LOGISTER_ADMIN_EMAILS"]
    example.run
  ensure
    ENV["LOGISTER_ADMIN_EMAILS"] = original
  end

  def document
    Nokogiri::HTML.parse(response.body)
  end

  def changes(project)
    InstanceSettingChange.where(key: "project_rate_limit.#{project.id}").order(:id)
  end

  describe "PATCH /projects/:uuid/rate_limit" do
    it "allows app admins to set overrides for projects they do not own" do
      ENV["LOGISTER_ADMIN_EMAILS"] = users(:one).email
      sign_in users(:one)
      project = projects(:two)

      patch project_rate_limit_path(project), params: {
        project: {
          public_api_rate_limit_requests_override: "2400",
          public_api_rate_limit_period_seconds_override: "120",
          public_api_auth_failure_rate_limit_requests_override: "240"
        }
      }

      expect(response).to redirect_to(settings_limits_project_path(project))
      expect(project.reload.public_api_rate_limit_requests_override).to eq(2400)
      expect(project.public_api_rate_limit_period_seconds_override).to eq(120)
      expect(project.public_api_auth_failure_rate_limit_requests_override).to eq(240)
    end

    it "clears overrides when app admins submit blank values" do
      ENV["LOGISTER_ADMIN_EMAILS"] = users(:one).email
      sign_in users(:one)
      project = projects(:two)
      project.update!(
        public_api_rate_limit_requests_override: 2400,
        public_api_rate_limit_period_seconds_override: 120,
        public_api_auth_failure_rate_limit_requests_override: 240
      )

      patch project_rate_limit_path(project), params: {
        project: {
          public_api_rate_limit_requests_override: "",
          public_api_rate_limit_period_seconds_override: "",
          public_api_auth_failure_rate_limit_requests_override: ""
        }
      }

      expect(response).to redirect_to(settings_limits_project_path(project))
      expect(project.reload.public_api_rate_limit_requests_override).to be_nil
      expect(project.public_api_rate_limit_period_seconds_override).to be_nil
      expect(project.public_api_auth_failure_rate_limit_requests_override).to be_nil
    end

    it "does not allow project owners who are not app admins to set overrides" do
      ENV["LOGISTER_ADMIN_EMAILS"] = users(:one).email
      sign_in users(:two)
      project = projects(:two)

      expect {
        patch project_rate_limit_path(project), params: {
          project: {
            public_api_rate_limit_requests_override: "2400",
            public_api_rate_limit_period_seconds_override: "120",
            public_api_auth_failure_rate_limit_requests_override: "240"
          }
        }
      }.not_to change { project.reload.public_api_rate_limit_requests_override }

      expect(response).to redirect_to(root_path)
    end
  end

  describe "for an instance admin" do
    let(:admin) { users(:one) }
    let(:project) { create(:project, name: "Harbor API") }

    before do
      ENV["LOGISTER_ADMIN_EMAILS"] = admin.email
      allow(Project).to receive_messages(default_public_api_rate_limit_requests: 1_200, default_public_api_rate_limit_period_seconds: 60, default_public_api_auth_failure_rate_limit_requests: 120)
      sign_in admin
    end

    it "says what applies, and that it is the default" do
      get settings_limits_project_path(project)

      expect(document.text.squish).to include("Harbor API follows this instance’s default. Each of its keys may send 1,200 requests a minute.")
      rows = document.css(".st-group").first.css(".st-row").map { |row| row.text.squish }
      expect(rows).to eq([ "Accepted requests For each key and endpoint 1,200 a minute Instance default", "Failed sign-ins For each address that tries one of this project’s keys 120 a minute Instance default" ])
      expect(document.at_css("a[href='#{settings_limits_change_project_path(project)}']").text).to eq("Set a limit for this project")
      expect(document.at_css("a[href='#{admin_installation_section_path("authentication")}']")).to be_present
      expect(document.at_css("dialog#reset_limit")).to be_nil
    end

    it "sets a limit, records who did and says what applies now" do
      get settings_limits_change_project_path(project)
      expect(document.at_css("h1").text).to eq("How much may Harbor API send?")
      expect(document.css("input[type='number']").map { |field| [ field["value"], field["placeholder"] ] }).to eq([ [ nil, "1,200" ], [ nil, "60" ], [ nil, "120" ] ])

      expect {
        patch project_rate_limit_path(project), params: { project: { public_api_rate_limit_requests_override: "3000", public_api_rate_limit_period_seconds_override: "", public_api_auth_failure_rate_limit_requests_override: "" } }
      }.to change { changes(project).count }.by(1)

      expect(changes(project).last).to have_attributes(action: "updated", actor: admin)
      follow_redirect!
      expect(document.at_css(".st-banner").text.squish).to include("Harbor API has its own limit now", "Each of its keys may send 3,000 requests a minute. This applies to the next request.")
      rows = document.css(".st-group").first.css(".st-row").map { |row| row.text.squish }
      expect(rows).to match([ a_string_ending_with("3,000 a minute This project"), a_string_ending_with("Instance default") ])
      expect(document.at_css("dialog#reset_limit").text.squish).to include("each key may send 1,200 a minute instead of 3,000 a minute", "Other projects are not affected.")
    end

    it "goes back to the default, once, and records it" do
      project.update!(public_api_rate_limit_requests_override: 3_000, public_api_auth_failure_rate_limit_requests_override: 10)

      delete project_rate_limit_path(project)

      expect(project.reload).to have_attributes(public_api_rate_limit_requests_override: nil, public_api_auth_failure_rate_limit_requests_override: nil)
      expect(changes(project).last).to have_attributes(action: "removed", actor: admin)
      expect(flash[:settings_banner]["title"]).to eq("Harbor API follows the instance default again")

      expect { delete project_rate_limit_path(project) }.not_to change { changes(project).count }
      expect(flash[:notice]).to eq("Harbor API already follows the instance default.")
    end

    it "records nothing when nothing changed" do
      expect { patch project_rate_limit_path(project), params: { project: { public_api_rate_limit_requests_override: "" } } }.not_to change { changes(project).count }

      expect(response).to redirect_to(settings_limits_project_path(project))
      expect(flash[:notice]).to eq("Nothing changed. The same limit still applies.")
    end

    it "keeps what was typed when a number is refused, and names the field" do
      patch project_rate_limit_path(project), params: { project: { public_api_rate_limit_requests_override: "0", public_api_rate_limit_period_seconds_override: "90000", public_api_auth_failure_rate_limit_requests_override: "lots" } }

      expect(response).to have_http_status(:unprocessable_content)
      alert = document.at_css(".st-banner[role='alert']").text.squish
      expect(alert).to include("The limit wasn’t saved", "Accepted requests must be greater than or equal to 1", "Period in seconds must be less than or equal to 86400", "Failed sign-ins is not a number")
      expect(document.at_css("#limit_public_api_rate_limit_requests_override")["value"]).to eq("0")
      expect(project.reload.public_api_rate_limit_requests_override).to be_nil
      expect(changes(project)).to be_empty
    end
  end

  it "answers no one else, whatever their role on the project" do
    ENV["LOGISTER_ADMIN_EMAILS"] = "someone@example.com"
    project = create(:project, user: users(:one))

    [ [ :get, settings_limits_change_project_path(project) ], [ :patch, project_rate_limit_path(project) ], [ :delete, project_rate_limit_path(project) ] ].each do |verb, path|
      sign_in users(:one)
      public_send(verb, path)
      expect(response).to redirect_to(root_path), "#{verb} #{path}"
    end
    get settings_limits_project_path(project)
    expect(response).to have_http_status(:not_found)
  end
end
