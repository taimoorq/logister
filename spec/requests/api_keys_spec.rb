# frozen_string_literal: true

require "rails_helper"
require "nokogiri"

RSpec.describe "Api keys", type: :request do
  let(:owner) { create(:user) }
  let(:project) { create(:project, user: owner, name: "Harbor API") }

  def document
    Nokogiri::HTML.parse(response.body)
  end

  def row(title)
    document.css(".st-row-item").find { |item| item.at_css(".st-row-title")&.text&.strip == title }
  end

  def member(role)
    create(:user).tap { |user| create(:project_membership, project: project, user: user, role: role) }
  end

  describe "the API keys page" do
    before { sign_in owner }

    it "shows active keys with their last use, the endpoint and the limit, and folds revoked keys away" do
      create(:api_key, project: project, user: owner, name: "production", last_used_at: 2.minutes.ago)
      create(:api_key, project: project, user: owner, name: "ci")
      create(:api_key, project: project, user: owner, name: "old laptop", revoked_at: 1.day.ago)

      get settings_keys_project_path(project)

      expect(document.at_css(".st-lead").text).to include("2 keys can send data to Harbor API.", "used 2 minutes ago")
      expect(row("production").text).to include("used 2 minutes ago")
      expect(row("ci").text).to include("never used")
      expect(row("old laptop")).to be_nil
      expect(row("Revoked keys").text).to include("1")
      expect(row("Ingest endpoint").at_css("[data-copy-text-value]")["data-copy-text-value"]).to eq(api_v1_ingest_events_url)
      expect(row("Limit").text).to include("requests a minute per key", "Set for the whole instance")
      expect(row("Setup guide for Ruby gem").at_css("a")["href"]).to eq(setup_project_path(project))
    end

    it "shows the project's own limit when it has one" do
      project.update!(public_api_rate_limit_requests_override: 300)

      get settings_keys_project_path(project)

      expect(row("Limit").text).to include("300 requests a minute per key", "Set for this project")
    end

    it "says in the dialog what a revoked key stops, including mobile tokens, and what keeps working" do
      project.update_columns(integration_kind: "ios")
      key = create(:api_key, project: project, user: owner, name: "production", last_used_at: 3.hours.ago)
      create(:api_key, project: project, user: owner, name: "ci")
      create(:mobile_ingest_token, project: project, api_key: key, platform: "ios")

      get settings_keys_project_path(project)

      form = document.at_css("form[action='#{project_api_key_path(project, key)}']")
      expect(document.at_css("##{form['data-confirm-dialog']}").text.squish).to include(
        "Revoke production?",
        "Anything that sends data with production is refused at once. It was last used about 3 hours ago.",
        "The 1 mobile token issued with it stops working too.",
        "A revoked key can’t be turned on again.",
        "The other active key keeps working."
      )
    end

    it "warns when the key is the last one" do
      key = create(:api_key, project: project, user: owner)

      get settings_keys_project_path(project)

      form = document.at_css("form[action='#{project_api_key_path(project, key)}']")
      expect(document.at_css("##{form['data-confirm-dialog']}").text).to include("has no other active key, so it receives nothing until you create one")
    end

    it "lists revoked keys on their own page with the way back" do
      create(:api_key, project: project, user: owner, name: "old laptop", revoked_at: 1.day.ago)

      get settings_keys_revoked_project_path(project)

      expect(row("old laptop").text).to include("Revoked")
      expect(document.at_css(".st-back")["href"]).to eq(settings_keys_project_path(project))
    end

    it "offers no new key while the project is archived" do
      archived = create(:project, :archived, user: owner)

      get settings_keys_project_path(archived)

      expect(document.at_css("a[href='#{settings_keys_new_project_path(archived)}']")).to be_nil
      expect(document.at_css(".st-banner").text).to include("is archived, so it can’t have new keys")
    end
  end

  describe "creating a key" do
    it "shows the key once, on a second step without a way back" do
      sign_in owner
      get settings_keys_new_project_path(project)
      expect(document.at_css(".st-step[aria-current='step'], [aria-current='step']").text).to include("Name it")

      expect { post project_api_keys_path(project), params: { api_key: { name: "production" } } }.to change(ApiKey, :count).by(1)
      expect(response).to redirect_to(settings_keys_copy_project_path(project))
      token = flash[:new_api_key_token]

      follow_redirect!
      expect(response.headers["Cache-Control"]).to include("no-store")
      expect(document.at_css(".settings-secret code").text).to eq(token)
      expect(document.at_css("meta[name='turbo-cache-control']")["content"]).to eq("no-cache")
      expect(document.at_css(".st-task-back")).to be_nil
      expect(document.at_css("input[type='checkbox'][required]")).to be_present
      expect(project.api_keys.last).to have_attributes(name: "production", user: owner)

      get settings_keys_copy_project_path(project)
      expect(response).to redirect_to(settings_keys_project_path(project))
      expect(flash[:alert]).to include("shows a key once", "revoke it and create another")
    end

    it "says no key was created when it has no name" do
      sign_in owner

      expect { post project_api_keys_path(project), params: { api_key: { name: "" } } }.not_to change(ApiKey, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(document.at_css("[role='alert']").text).to include("No key was created", "Name can't be blank", "try again")
    end

    it "creates no key for an archived project and says what to do first" do
      archived = create(:project, :archived, user: owner)
      sign_in owner

      expect { post project_api_keys_path(archived), params: { api_key: { name: "late" } } }.not_to change(ApiKey, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(document.at_css(".st-banner").text).to include("No key was created. Restore the project first, then create a key.")
    end

    it "goes back to the setup guide when it was asked there" do
      sign_in owner
      post project_api_keys_path(project), params: { api_key: { name: "production" }, setup_return: "receive_data/api_key" }

      expect(response).to redirect_to(setup_step_project_path(project, group: "receive_data", step: "api_key"))
      expect(flash[:new_api_key_token]).to be_present
    end

    it "is open to project admins and closed to members" do
      sign_in member(:admin)
      post project_api_keys_path(project), params: { api_key: { name: "from an admin" } }
      expect(response).to redirect_to(settings_keys_copy_project_path(project))

      sign_in member(:viewer)
      expect { post project_api_keys_path(project), params: { api_key: { name: "no" } } }.not_to change(ApiKey, :count)
      expect(response).to have_http_status(:not_found)
    end
  end

  describe "revoking a key" do
    let!(:key) { create(:api_key, project: project, user: owner, name: "production") }

    it "stops the key and says what is left" do
      sign_in member(:admin)

      delete project_api_key_path(project, key)

      expect(key.reload).not_to be_active
      expect(response).to redirect_to(settings_keys_project_path(project))
      follow_redirect!
      expect(document.at_css(".st-banner").text).to include("production is revoked", "Harbor API has no active key now")
    end

    it "is closed to members" do
      sign_in member(:viewer)

      delete project_api_key_path(project, key)

      expect(response).to have_http_status(:not_found)
      expect(key.reload).to be_active
    end
  end
end
