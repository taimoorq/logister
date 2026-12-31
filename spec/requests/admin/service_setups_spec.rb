# frozen_string_literal: true

require "rails_helper"

# The two-step tasks for archive storage and the GitHub App.
RSpec.describe "Set up a service", type: :request do
  include_context "clean instance environment"

  before do
    users(:one).update!(application_admin: true)
    sign_in users(:one)
    allow(InstanceConfiguration::Runtime).to receive(:apply!)
  end

  def banner
    Nokogiri::HTML(response.body).at_css(".st-banner")&.text&.squish
  end

  def field_error(key)
    Nokogiri::HTML(response.body).at_css("#setting_#{key.tr('.', '_')}_field_error")&.text&.squish
  end

  describe "S3 storage" do
    let(:bucket) { { "archive_storage.bucket" => "acme-archives", "archive_storage.region" => "eu-west-1", "archive_storage.endpoint" => "", "archive_storage.force_path_style" => "0" } }
    let(:access) { { "archive_storage.access_key_id" => "AKIATYPED", "archive_storage.secret_access_key" => "typed-secret" } }

    def step(name, settings)
      patch admin_archive_storage_setup_step_path(name), params: { settings: settings }
    end

    it "checks the bucket with the typed key, then saves everything and finishes" do
      get admin_archive_storage_setup_path
      expect(response).to redirect_to("/admin/archive-storage/setup/bucket")
      step("bucket", bucket)
      expect(response).to redirect_to("/admin/archive-storage/setup/access")
      expect(InstanceSetting.count).to eq(0)

      tried = stub_checks(diagnostic(true, service: "s3"))
      step("access", access)

      expect(tried.first).to include("archive_storage.service" => "s3", "archive_storage.bucket" => "acme-archives", "archive_storage.secret_access_key" => "typed-secret")
      expect(response).to redirect_to("/admin/archive-storage/setup/done")
      expect(InstanceConfiguration.value("archive_storage.service")).to eq("s3")
      follow_redirect!
      expect(page_text).to include("Archives go to acme-archives", "It is in use now. Nothing has to restart.", "Archives that already exist stay where they were written")
      expect(response.body).not_to include("typed-secret")
    end

    it "saves nothing when the bucket can't be used" do
      step("bucket", bucket)
      stub_checks(diagnostic(false, error_class: "Aws::S3::Errors::NoSuchBucket"))
      step("access", access)

      expect(response).to have_http_status(:unprocessable_content)
      expect(banner).to include("The bucket can’t be used yet", "Check the bucket, the region and both parts of the access key.", "Nothing was saved, so archives go where they went before.")
      expect(InstanceSetting.count).to eq(0)
      expect(InstanceConfiguration.value("archive_storage.service")).to eq("local")
    end

    it "names what is missing" do
      step("bucket", bucket.merge("archive_storage.bucket" => ""))
      expect(field_error("archive_storage.bucket")).to include("Type the name of the bucket.")

      step("bucket", bucket.merge("archive_storage.endpoint" => "storage"))
      expect(field_error("archive_storage.endpoint")).to include("Type a web address that starts with https:// or http://.")

      step("bucket", bucket)
      step("access", { "archive_storage.access_key_id" => "", "archive_storage.secret_access_key" => "" })
      expect(response).to have_http_status(:unprocessable_content)
      expect(field_error("archive_storage.access_key_id")).to match(/Type the access key ID for this bucket\./i)
      expect(field_error("archive_storage.secret_access_key")).to match(/Type the secret access key for this bucket\./i)
    end

    it "opens the access key only after a bucket, and the finish only after it works" do
      get admin_archive_storage_setup_step_path("access")
      expect(response).to redirect_to("/admin/archive-storage/setup/bucket")

      get admin_archive_storage_setup_step_path("done")
      expect(response).to redirect_to("/admin/archive-storage")
    end

    it "explains when the environment keeps archives on local disk" do
      ENV["LOGISTER_ARCHIVE_STORAGE_SERVICE"] = "local"
      get admin_archive_storage_setup_path

      expect(response).to redirect_to("/admin/archive-storage")
      expect(flash[:alert]).to include("Your deploy’s environment keeps archives on local disk with LOGISTER_ARCHIVE_STORAGE_SERVICE. Set it to s3 there and restart")
    end
  end

  describe "the GitHub App" do
    let(:pem) { typed_private_key }

    def step(name, settings)
      patch admin_github_setup_step_path(name), params: { settings: settings }
    end

    it "asks GitHub to accept the typed App, then saves everything and finishes" do
      get admin_github_setup_path
      expect(response).to redirect_to("/admin/github/setup/app")
      follow_redirect!
      expect(page_text).to include("Webhook address for GitHub", "/github/webhooks")

      step("app", { "github.app_id" => "12345", "github.app_slug" => "acme-logister" })
      expect(response).to redirect_to("/admin/github/setup/keys")
      tried = stub_checks(diagnostic(true, configured: true))
      step("keys", { "github.private_key" => pem, "github.webhook_secret" => "hook-secret" })

      expect(tried.first["github.app_id"].to_s).to eq("12345")
      expect(tried.first["github.private_key"]).to include("typed")
      expect(response).to redirect_to("/admin/github/setup/done")
      expect(InstanceConfiguration.value("github.webhook_secret")).to eq("hook-secret")
      follow_redirect!
      expect(page_text).to include("The GitHub App is set up", "The webhook secret isn’t tested until GitHub sends its first webhook.")
      expect(response.body).not_to include("hook-secret", "BEGIN RSA")
    end

    it "saves nothing when GitHub refuses the App" do
      step("app", { "github.app_id" => "12345", "github.app_slug" => "acme-logister" })
      stub_checks(diagnostic(false, error_class: "OpenSSL::PKey::RSAError"))
      step("keys", { "github.private_key" => pem, "github.webhook_secret" => "hook-secret" })

      expect(response).to have_http_status(:unprocessable_content)
      expect(banner).to include("GitHub didn’t accept the App", "Check that the App ID and the private key belong to the same App.", "Nothing was saved.")
      expect(InstanceSetting.count).to eq(0)
      expect(response.body).not_to include("hook-secret", "BEGIN RSA")
    end

    it "names what is wrong in each field" do
      step("app", { "github.app_id" => "acme", "github.app_slug" => "https://github.com/apps/acme" })
      expect(field_error("github.app_id")).to include("Type the App ID, which is a number.")
      expect(field_error("github.app_slug")).to include("Type only the last part of the App’s address, such as my-logister.")

      step("app", { "github.app_id" => "12345", "github.app_slug" => "acme-logister" })
      step("keys", { "github.private_key" => "", "github.webhook_secret" => "" })
      expect(field_error("github.private_key")).to include("Paste the private key you generated in GitHub.")
      expect(field_error("github.webhook_secret")).to include("Type the webhook secret you set in GitHub.")

      step("keys", { "github.private_key" => "abc", "github.webhook_secret" => "hook-secret" })
      expect(field_error("github.private_key")).to include("Paste the whole .pem file, including its first and last lines.")
    end

    it "opens the keys only after the App, and the finish only after it works" do
      get admin_github_setup_step_path("keys")
      expect(response).to redirect_to("/admin/github/setup/app")

      get admin_github_setup_step_path("done")
      expect(response).to redirect_to("/admin/github")
    end
  end

  describe "the project that gets this Logister's errors" do
    let(:turbo) { { "Accept" => "text/vnd.turbo-stream.html" } }

    it "connects the chosen project and answers in its row" do
      patch admin_self_monitoring_project_path, params: { project_uuid: projects(:one).uuid }, headers: turbo

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Saved. ")
      expect(Installation.current.self_monitoring_project).to eq(projects(:one))
      expect(Installation.current.self_monitoring_api_key.project).to eq(projects(:one))

      get admin_settings_page_path("monitoring")
      chosen = Nokogiri::HTML(response.body).at_css("#self_monitoring_project option[selected]")
      expect(chosen["value"]).to eq(projects(:one).uuid)
      expect(page_text).to include("Project chosen for this Logister’s errors")
    end

    it "takes someone who came from a project's setup guide to the page" do
      patch admin_self_monitoring_project_path, params: { project_uuid: projects(:one).uuid, answer: "page" }

      expect(response).to redirect_to("/admin/monitoring")
      follow_redirect!
      expect(banner).to include("Saved")
    end

    it "refuses a project that can't receive them" do
      projects(:one).update!(archived_at: Time.current)

      [ projects(:one).uuid, "", "nothing" ].each do |uuid|
        patch admin_self_monitoring_project_path, params: { project_uuid: uuid }, headers: turbo
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("Not saved. Choose a Ruby project that isn’t archived.")
      end
      expect(Installation.current.self_monitoring_project).to be_nil
    end
  end

  describe "projects with their own rate limit" do
    it "lists them with who set the limit and when, and opens a project's own settings" do
      projects(:one).update!(public_api_rate_limit_requests_override: 3000)
      get admin_settings_page_path("rate-limits")
      expect(page_text).to include(projects(:one).name, "Set in the project’s settings", "3,000 a minute", "1 project has its own limit.")

      InstanceConfiguration::ProjectRateLimitOverrides.record_change!(projects(:one), actor: users(:one))
      get admin_settings_page_path("rate-limits")
      expect(page_text).to include("Set by #{users(:one).name.presence || users(:one).email} on")

      get admin_project_rate_limit_path(project_uuid: projects(:two).uuid)
      expect(response).to redirect_to(settings_project_path(projects(:two), section: "admin"))
      follow_redirect!
      expect(response).to have_http_status(:ok)
    end

    it "does not find a project that isn't there" do
      get admin_project_rate_limit_path(project_uuid: "nothing")

      expect(response).to have_http_status(:not_found)
    end
  end
end
