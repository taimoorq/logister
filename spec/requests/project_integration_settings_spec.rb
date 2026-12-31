# frozen_string_literal: true

require "rails_helper"
require "cgi"

RSpec.describe "Project integration settings", type: :request do
  include ActiveJob::TestHelper

  def document
    Nokogiri::HTML.parse(response.body)
  end

  def group(title)
    document.css(".st-group").find { |node| node.at_css(".st-group-title")&.text == title }
  end

  describe "PATCH /projects/:uuid/integration_setting" do
    it "keeps live integration settings immutable while the project is archived" do
      project = create(:project, :android, :archived, user: users(:one))
      sign_in users(:one)

      expect do
        patch project_integration_setting_path(project), params: {
          project_integration_setting: {
            provider: "google_play",
            enabled: "1",
            external_project_id: "com.acme.shop",
            credential_reference: "LOGISTER_INTEGRATION_GOOGLE_PLAY_REPORTING_CREDENTIALS"
          }
        }
      end.not_to change(ProjectIntegrationSetting, :count)

      expect(response).to redirect_to(settings_store_project_path(project))
      expect(flash[:alert]).to include("paused while this project is archived")
    end

    it "updates an owned Cloudflare Pages project setting" do
      project = create(:project, :cloudflare_pages, user: users(:one))
      sign_in users(:one)

      patch project_integration_setting_path(project), params: {
        project_integration_setting: {
          provider: "cloudflare_pages",
          enabled: "1",
          account_id: " account-123 ",
          external_project_name: " marketing-site ",
          external_project_id: "pages-project-id",
          credential_reference: " CLOUDFLARE_API_TOKEN "
        }
      }

      expect(response).to redirect_to(settings_store_project_path(project))
      setting = ProjectIntegrationSetting.find_by!(project: project, provider: "cloudflare_pages")
      expect(setting).to be_enabled
      expect(setting.account_id).to eq("account-123")
      expect(setting.external_project_name).to eq("marketing-site")
      expect(setting.external_project_id).to eq("pages-project-id")
      expect(setting.credential_reference).to eq("CLOUDFLARE_API_TOKEN")
    end

    it "rejects a Google Play credential reference outside the integration allowlist" do
      project = create(:project, :android, user: users(:one))
      sign_in users(:one)

      patch project_integration_setting_path(project), params: {
        project_integration_setting: {
          provider: "google_play",
          enabled: "1",
          external_project_id: "com.acme.shop",
          credential_reference: "SECRET_KEY_BASE"
        }
      }

      expect(response).to have_http_status(:unprocessable_content)
      expect(CGI.unescapeHTML(response.body)).to include("must name an environment variable that starts with LOGISTER_INTEGRATION_")
      expect(ProjectIntegrationSetting.find_by(project: project, provider: "google_play")).to be_nil
    end

    it "shows the step again with what is wrong, by the names on the form" do
      project = create(:project, :cloudflare_pages, user: users(:one))
      sign_in users(:one)

      patch project_integration_setting_path(project), params: {
        project_integration_setting: {
          provider: "cloudflare_pages",
          enabled: "1",
          account_id: "",
          external_project_name: "",
          credential_reference: "CLOUDFLARE_API_TOKEN"
        }
      }

      expect(response).to have_http_status(:unprocessable_content)
      expect(document.at_css(".st-task-exit")["href"]).to eq(settings_store_project_path(project))
      expect(document.at_css(".st-banner[role='alert']").text.squish).to include("Cloudflare Pages wasn’t connected", "Cloudflare account ID can't be blank", "Fix that, then try again.")
      expect(document.at_css("input[name='project_integration_setting[credential_reference]']")["value"]).to eq("CLOUDFLARE_API_TOKEN")
    end

    it "allows project admins to update platform settings" do
      project = create(:project, :cloudflare_pages, user: users(:one))
      create(:project_membership, project: project, user: users(:two), role: :admin)
      sign_in users(:two)

      patch project_integration_setting_path(project), params: {
        project_integration_setting: {
          provider: "cloudflare_pages",
          enabled: "1",
          account_id: "account-123",
          external_project_name: "marketing-site",
          credential_reference: "CLOUDFLARE_API_TOKEN"
        }
      }

      expect(response).to redirect_to(settings_store_project_path(project))
      expect(ProjectIntegrationSetting.find_by!(project: project)).to be_enabled
    end

    it "does not allow viewers to update platform settings" do
      project = create(:project, :cloudflare_pages, user: users(:one))
      create(:project_membership, project: project, user: users(:two), role: :viewer)
      sign_in users(:two)

      patch project_integration_setting_path(project), params: {
        project_integration_setting: {
          provider: "cloudflare_pages",
          enabled: "1",
          account_id: "account-123",
          external_project_name: "marketing-site",
          credential_reference: "CLOUDFLARE_API_TOKEN"
        }
      }

      expect(response).to have_http_status(:not_found)
      expect(ProjectIntegrationSetting.where(project: project)).to be_empty
    end

    it "configures Google Play only for an Android project and preserves allowed tracks" do
      project = create(:project, :android, user: users(:one))
      sign_in users(:one)

      patch project_integration_setting_path(project), params: {
        project_integration_setting: {
          provider: "google_play",
          enabled: "1",
          external_project_id: "com.acme.shop",
          credential_reference: "LOGISTER_INTEGRATION_GOOGLE_PLAY_REPORTING_CREDENTIALS",
          metadata: { track_allowlist: %w[internal production] }
        }
      }

      expect(response).to redirect_to(settings_store_project_path(project))
      setting = project.integration_settings.find_by!(provider: "google_play")
      expect(setting).to be_configured
      expect(setting.metadata["track_allowlist"]).to eq(%w[internal production])
    end

    it "stores App Store Connect secret references only for an iOS project" do
      project = create(:project, :ios, user: users(:one))
      sign_in users(:one)

      patch project_integration_setting_path(project), params: {
        project_integration_setting: {
          provider: "app_store_connect",
          enabled: "1",
          external_project_id: "com.acme.shop",
          account_id: "issuer-123",
          external_project_name: "KEY123",
          credential_reference: "LOGISTER_INTEGRATION_APP_STORE_CONNECT_PRIVATE_KEY"
        }
      }

      expect(response).to redirect_to(settings_store_project_path(project))
      setting = project.integration_settings.find_by!(provider: "app_store_connect")
      expect(setting).to be_configured
      expect(setting.credential_reference).to eq("LOGISTER_INTEGRATION_APP_STORE_CONNECT_PRIVATE_KEY")
    end
  end

  describe "POST /projects/:uuid/integration_setting/import" do
    it "does not queue distribution imports for archived projects" do
      project = create(:project, :ios, :archived, user: users(:one))
      setting = create(
        :project_integration_setting,
        project: project,
        provider: "app_store_connect",
        enabled: true,
        external_project_id: "com.acme.shop",
        account_id: "issuer-123",
        external_project_name: "KEY123",
        credential_reference: "LOGISTER_INTEGRATION_APP_STORE_CONNECT_PRIVATE_KEY"
      )
      sign_in users(:one)

      expect do
        post project_integration_setting_import_path(project, provider: "app_store_connect")
      end.not_to have_enqueued_job(AppStoreConnectImportJob).with(setting.id)

      expect(response).to redirect_to(settings_store_project_path(project))
    end

    it "queues the source-specific App Store Connect importer" do
      project = create(:project, :ios, user: users(:one))
      setting = create(
        :project_integration_setting,
        project: project,
        provider: "app_store_connect",
        enabled: true,
        external_project_id: "com.acme.shop",
        account_id: "issuer-123",
        external_project_name: "KEY123",
        credential_reference: "LOGISTER_INTEGRATION_APP_STORE_CONNECT_PRIVATE_KEY"
      )
      sign_in users(:one)

      expect do
        post project_integration_setting_import_path(project, provider: "app_store_connect")
      end.to have_enqueued_job(AppStoreConnectImportJob).with(setting.id)

      expect(response).to redirect_to(settings_store_project_path(project))
    end
  end

  describe "the store page" do
    let(:owner) { users(:one) }

    def connect(project, provider, **attributes)
      create(:project_integration_setting, project: project, provider: provider, enabled: true, external_project_id: "com.acme.shop",
             account_id: (provider == "app_store_connect" ? "issuer-123" : nil), external_project_name: (provider == "app_store_connect" ? "KEY123" : nil),
             credential_reference: "LOGISTER_INTEGRATION_STORE_KEY", **attributes)
    end

    it "offers one next step before anything is connected, for each kind of project" do
      { ios: "App Store", android: "Google Play", cloudflare_pages: "Cloudflare Pages" }.each do |type, title|
        project = create(:project, type, user: owner)
        sign_in owner

        get settings_store_project_path(project)

        expect(document.at_css("h1").text).to eq(title)
        expect(document.at_css(".st-pill").text).to eq("Not connected")
        expect(document.at_css(".st-next a")["href"]).to eq(settings_store_connect_project_path(project))
        expect(group("Disconnect")).to be_nil
      end
    end

    it "is not found for a project type without a store, or for a member" do
      project = create(:project, :ios, user: owner)
      create(:project_membership, project: project, user: users(:two))
      ruby = create(:project, :ruby, user: owner)

      [ [ owner, :get, settings_store_project_path(ruby) ], [ owner, :get, settings_store_connect_project_path(ruby) ], [ owner, :delete, project_integration_setting_path(ruby) ],
        [ users(:two), :get, settings_store_project_path(project) ], [ users(:two), :get, settings_store_connect_project_path(project) ],
        [ users(:two), :delete, project_integration_setting_path(project) ] ].each do |person, verb, path|
        sign_in person
        public_send(verb, path)
        expect(response).to have_http_status(:not_found), "#{person.email} #{verb} #{path}"
      end
    end

    it "asks for the name of the server variable, never the key" do
      project = create(:project, :ios, user: owner)
      sign_in owner

      get settings_store_connect_project_path(project)

      expect(document.css("label.st-label").map(&:text)).to eq([ "Bundle identifier", "Issuer ID", "Key ID", "Name of the server variable with the key" ])
      field = document.at_css("#store_credential_reference")
      expect(document.at_css("##{field["aria-describedby"]}").text).to include("An admin of this Logister stores the key on the server", "Enter only the name. The key is never shown here.")
    end

    it "shows a working connection as rows, with importing now as the page's action" do
      project = create(:project, :android, user: owner)
      connect(project, "google_play", last_imported_at: 5.minutes.ago, metadata: {
        "track_allowlist" => %w[internal production],
        "reporting" => {
          "window" => { "start" => "2026-12-01", "end" => "2026-12-07", "time_zone" => "America/Los_Angeles" },
          "crash_rates" => { "rows" => [ {}, {} ] }, "anr_rates" => { "rows" => [ {} ] }, "anomalies" => { "anomalies" => [] },
          "release_filter_options" => { "tracks" => [ { "servingReleases" => [ {}, {} ] } ] }
        }
      })
      sign_in owner

      get settings_store_project_path(project)

      expect(document.at_css(".st-pill").text).to eq("Connected")
      expect(document.text.squish).to include("Reports for com.acme.shop are imported from Google Play every 15 minutes. The last import was 5 minutes ago.")
      expect(document.at_css("form[action='#{project_integration_setting_import_path(project, provider: "google_play")}'] button").text).to eq("Import now")
      expect(group("Connection").text.squish).to include("Package name com.acme.shop", "LOGISTER_INTEGRATION_STORE_KEY", "Internal and Production")
      expect(group("What was imported").text.squish).to include("2026-12-01 to 2026-12-07", "Crash rates 2 rows", "ANR rates 1 row", "Anomalies 0", "1 track · 2 releases")
      dialog = document.at_css("dialog#disconnect_store").text.squish
      expect(dialog).to include("Disconnect Google Play from", "no longer imports reports from Google Play", "the last imported report", "The key on the server")
    end

    it "shows the last error and where to check the connection" do
      project = create(:project, :ios, user: owner)
      connect(project, "app_store_connect", metadata: { "last_error" => { "message" => "Apple refused the key.", "at" => 1.minute.ago.iso8601 } })
      sign_in owner

      get settings_store_project_path(project)

      expect(document.at_css(".st-pill").text).to eq("Needs a look")
      banner = document.at_css(".st-banner")
      expect(banner.text.squish).to include("The last import from App Store failed", "Apple refused the key. What was imported before is still here.")
      expect(banner.at_css("a")["href"]).to eq(settings_store_connect_project_path(project))
    end

    it "says a Cloudflare connection is only saved, because its importer does not run" do
      project = create(:project, :cloudflare_pages, user: owner)
      connect(project, "cloudflare_pages", account_id: "account-123", external_project_name: "marketing-site", credential_reference: "CLOUDFLARE_API_TOKEN")
      sign_in owner

      get settings_store_project_path(project)

      expect(document.at_css(".st-pill").text).to eq("Saved")
      expect(document.text).to include("The importer doesn’t run yet")
      expect(document.at_css("form[action*='import']")).to be_nil
    end

    it "keeps a connection of an archived project readable, and unchangeable" do
      project = create(:project, :ios, :archived, user: owner)
      connect(project, "app_store_connect")
      sign_in owner

      get settings_store_project_path(project)

      expect(document.text).to include("imports are paused", "What was imported stays available.", "com.acme.shop")
      expect(document.at_css("#store_enabled_switch")["disabled"]).to be_present
      expect(document.at_css("a[href='#{settings_store_connect_project_path(project)}']")).to be_nil
      expect(document.at_css("form[action*='import']")).to be_nil
      expect(group("Disconnect")).to be_nil

      get settings_store_connect_project_path(project)
      expect(response).to redirect_to(settings_store_project_path(project))
      expect { delete project_integration_setting_path(project) }.not_to change(ProjectIntegrationSetting, :count)

      get artifacts_project_path(project)
      expect(document.at_css("#upload-artifact input[type='submit'][value='Upload dSYM']")).to be_present
    end

    it "says what happens after connecting, and keeps the imported report when it changes" do
      project = create(:project, :android, user: owner)
      sign_in owner
      details = { external_project_id: "com.acme.shop", credential_reference: "LOGISTER_INTEGRATION_STORE_KEY" }

      patch project_integration_setting_path(project), params: { project_integration_setting: details.merge(enabled: "1") }
      expect(flash[:settings_banner]).to eq("title" => "Google Play is connected", "detail" => "The next import runs within 15 minutes, or start one now.")

      setting = project.integration_settings.first
      setting.update!(metadata: { "reporting" => { "window" => {} }, "track_allowlist" => %w[internal] })
      patch project_integration_setting_path(project), params: { project_integration_setting: details.merge(enabled: "0", metadata: { track_allowlist: [ "", "open" ] }) }
      expect(setting.reload.metadata).to eq("reporting" => { "window" => {} }, "track_allowlist" => %w[open])
      expect(flash[:settings_banner]).to eq("title" => "The Google Play connection is saved", "detail" => "Importing is off. Turn it on when the connection is complete.")
    end

    it "turns importing on and off in its row, and refuses it while something is missing" do
      project = create(:project, :ios, user: owner)
      setting = connect(project, "app_store_connect")
      sign_in owner

      patch project_integration_setting_path(project), params: { project_integration_setting: { enabled: "0" } }, as: :turbo_stream
      expect(response.body).to include("store_enabled_status", "Saved. Imports are off")
      expect(setting.reload).not_to be_enabled

      setting.update!(external_project_name: nil)
      patch project_integration_setting_path(project), params: { project_integration_setting: { enabled: "1" } }, as: :turbo_stream
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Not turned on. Fill in the connection first, then try again.")
      expect(setting.reload).not_to be_enabled
    end

    it "disconnects by deleting what was saved, and nothing else" do
      project = create(:project, :ios, user: owner)
      connect(project, "app_store_connect")
      sign_in owner

      expect { delete project_integration_setting_path(project) }.to change(ProjectIntegrationSetting, :count).by(-1)

      expect(response).to redirect_to(settings_store_project_path(project))
      expect(flash[:settings_banner]).to include("title" => "App Store is disconnected from #{project.name}", "detail" => a_string_including("The key on the server was not touched."))
    end

    it "says nothing was imported when the connection is not ready" do
      project = create(:project, :ios, user: owner)
      connect(project, "app_store_connect", enabled: false)
      sign_in owner

      expect { post project_integration_setting_import_path(project, provider: "app_store_connect") }.not_to have_enqueued_job(AppStoreConnectImportJob)

      expect(flash[:alert]).to eq("Nothing was imported. Fill in the App Store Connect connection and turn imports on first.")
    end
  end
end
