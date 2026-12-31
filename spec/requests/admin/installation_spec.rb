# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Admin installation", type: :request do
  let(:admin) { users(:one) }
  let(:installation) { Installation.current }

  before do
    admin.update!(application_admin: true)
    installation.claim!(admin)
    sign_in admin
    allow(InstanceConfiguration::Runtime).to receive(:apply!)
  end

  it "keeps every installation section available as a permanent admin path" do
    installation.update!(completed_at: Time.current)

    InstanceConfiguration::Registry.sections.each do |section|
      get admin_installation_section_path(section.slug)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(ERB::Util.html_escape(section.label), section.description)
    end
  end

  it "shows and updates the explicit local self-monitoring project" do
    get admin_installation_section_path("observability")

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Local error-reporting project", "Connect self-monitoring project")

    patch admin_installation_self_monitoring_path, params: { project_uuid: projects(:one).uuid }

    expect(response).to redirect_to(admin_installation_section_path("observability"))
    expect(flash[:notice]).to include("connected for local self-monitoring")
    expect(installation.reload.self_monitoring_project).to eq(projects(:one))
    expect(installation.self_monitoring_api_key.project).to eq(projects(:one))
  end

  it "guides administrators through core setup before optional add-ons" do
    get admin_installation_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Continue with General", "1. Finish the core install", "2. Add only what you need")
    expect(response.body).to include("Invite and notify people", "Scale and retain telemetry", "Connect source and protect access", "Operate the public instance")
    InstanceConfiguration::Registry.sections.each do |section|
      expect(response.body).to include(admin_installation_section_path(section.slug))
    end
  end

  it "does not lock an upgraded instance when an administrator opens installation maintenance" do
    installation.destroy!

    get admin_installation_path
    expect(response).to have_http_status(:ok)
    expect(Installation.current).to have_attributes(
      claimed_by_user: admin,
      completed_at: nil,
      onboarding_required: false
    )

    get dashboard_path

    expect(response).to have_http_status(:ok)
  end

  it "keeps fresh first-administrator onboarding inside the required checks" do
    installation.update!(completed_at: nil, onboarding_required: true)

    get dashboard_path

    expect(response).to redirect_to(admin_installation_path)
    expect(flash[:alert]).to eq("Finish the required installation checks before continuing.")
  end

  it "accepts legacy underscore section URLs while advertising hyphenated paths" do
    get admin_installation_section_path("background_jobs")

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('/admin/installation/background-jobs')
    expect(response.body).to include('data-turbo="false"')
  end

  it "shows an environment override without exposing a secret value" do
    original = ENV["REDIS_URL"]
    ENV["REDIS_URL"] = "rediss://user:environment-secret@redis.example/0"
    InstanceConfiguration.save_section!(
      "background_jobs",
      values: { "background_jobs.redis_url" => "redis://saved-fallback.example/0" },
      clear_keys: [],
      actor: admin
    )

    get admin_installation_section_path("background-jobs")

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Environment override active", "REDIS_URL", "encrypted fallback is saved")
    expect(response.body).not_to include("environment-secret", "saved-fallback")
  ensure
    ENV["REDIS_URL"] = original
  end

  it "marks a previously verified section as changed when an environment override changes" do
    original = ENV["LOGISTER_PUBLIC_URL"]
    ENV.delete("LOGISTER_PUBLIC_URL")
    installation.step_for("general").mark_verified!(
      fingerprint: InstanceConfiguration.fingerprint("general"),
      user: admin,
      details: {}
    )
    ENV["LOGISTER_PUBLIC_URL"] = "https://changed.example.com"

    get admin_installation_section_path("general")

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Environment override active", "LOGISTER_PUBLIC_URL", "Changed")
  ensure
    ENV["LOGISTER_PUBLIC_URL"] = original
  end

  it "saves editable fallback settings and records a redacted audit event" do
    patch admin_installation_section_path("authentication"), params: {
      settings: {
        "authentication.turnstile_enabled" => "1",
        "authentication.turnstile_site_key" => "site-key",
        "authentication.turnstile_secret_key" => "secret-key"
      }
    }

    expect(response).to redirect_to(admin_installation_section_path("authentication"))
    expect(InstanceConfiguration.value("authentication.turnstile_site_key")).to eq("site-key")
    expect(InstanceConfiguration.value("authentication.turnstile_secret_key")).to eq("secret-key")
    expect(InstanceSettingChange.where(key: "authentication.turnstile_secret_key").last.details.to_json).not_to include("secret-key")
    expect(installation.installation_steps.find_by!(key: "authentication")).to be_configured
  end

  it "tests candidate values and persists verification against their fingerprint" do
    result = InstanceConfiguration::Diagnostics::Result.new(
      success: true,
      summary: "Redis is reachable.",
      details: { "redis" => "reachable" }
    )
    allow(InstanceConfiguration::Diagnostics).to receive(:call).and_return(result)

    patch admin_test_installation_section_path("background-jobs"), params: {
      settings: {
        "background_jobs.redis_url" => "redis://candidate.example/0",
        "background_jobs.sidekiq_concurrency" => "7"
      }
    }

    step = installation.installation_steps.find_by!(key: "background_jobs")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Check passed", "Redis is reachable")
    expect(step).to be_verified
    expect(step.configuration_fingerprint).to eq(
      InstanceConfiguration.fingerprint(
        "background_jobs",
        overrides: {
          "background_jobs.redis_url" => "redis://candidate.example/0",
          "background_jobs.sidekiq_concurrency" => "7"
        }
      )
    )
  end

  it "submits candidate checks through the form's CSRF-scoped settings URL" do
    result = InstanceConfiguration::Diagnostics::Result.new(
      success: true,
      summary: "Canonical URLs and sender identity are valid.",
      details: {}
    )
    allow(InstanceConfiguration::Diagnostics).to receive(:call).and_return(result)
    original_forgery_protection = ActionController::Base.allow_forgery_protection
    ActionController::Base.allow_forgery_protection = true

    get admin_installation_section_path("general")

    document = Nokogiri::HTML(response.body)
    form = document.at_css("form[action='#{admin_installation_section_path('general')}']")
    token = form.at_css("input[name='authenticity_token']")["value"]
    test_button = form.at_css("button[name='operation'][value='test']")
    expect(test_button).to be_present
    expect(test_button["formaction"]).to be_nil

    patch admin_installation_section_path("general"), params: {
      authenticity_token: token,
      operation: "test",
      settings: {
        "general.public_url" => "https://errors.example.com",
        "general.docs_url" => "https://errors.example.com/docs",
        "general.email_from" => "logister@example.com",
        "general.api_key_prefix" => "logister"
      }
    }

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Check passed", "Canonical URLs and sender identity are valid.")
  ensure
    ActionController::Base.allow_forgery_protection = original_forgery_protection
  end

  it "requires SMTP changes to be saved before sending delivery tests" do
    expect(InstanceConfiguration::Diagnostics).not_to receive(:call)

    patch admin_test_installation_section_path("email"), params: {
      settings: { "email.smtp_address" => "smtp.candidate.example.com" },
      test_recipient: "operator@example.com"
    }

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("Save these SMTP settings")
  end

  it "refuses to test a changed SMTP server with the saved password and audits the candidate host" do
    InstanceConfiguration.save_section!(
      "email",
      values: { "email.smtp_address" => "smtp.example.com", "email.smtp_password" => "saved-password" },
      clear_keys: [],
      actor: admin
    )
    expect(InstanceConfiguration::Diagnostics).not_to receive(:call)

    patch admin_test_installation_section_path("email"), params: {
      settings: { "email.smtp_address" => "smtp.attacker.test", "email.smtp_password" => "" }
    }

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("Re-enter SMTP password")
    audit = InstanceSettingChange.where(key: "section.email").last
    expect(audit).to have_attributes(action: "test_failed")
    expect(audit.details).to include("destination_host" => "smtp.attacker.test")
    expect(audit.details.to_json).not_to include("saved-password")
  end

  it "tests a changed SMTP server once the password is re-entered" do
    InstanceConfiguration.save_section!(
      "email",
      values: { "email.smtp_address" => "smtp.example.com", "email.smtp_password" => "saved-password" },
      clear_keys: [],
      actor: admin
    )
    result = InstanceConfiguration::Diagnostics::Result.new(success: true, summary: "SMTP authentication succeeded.", details: {})
    expect(InstanceConfiguration::Diagnostics).to receive(:call) do |_section, values:, **|
      expect(values).to include("email.smtp_address" => "smtp.new.example.com", "email.smtp_password" => "new-password")
      result
    end

    patch admin_test_installation_section_path("email"), params: {
      settings: { "email.smtp_address" => "smtp.new.example.com", "email.smtp_password" => "new-password" }
    }

    expect(response).to have_http_status(:ok)
    expect(InstanceSettingChange.where(key: "section.email").last.details).to include("destination_host" => "smtp.new.example.com")
  end

  it "refuses to save a changed destination that would reuse a saved secret" do
    InstanceConfiguration.save_section!(
      "clickhouse",
      values: { "clickhouse.url" => "https://clickhouse.example.com", "clickhouse.password" => "saved-password" },
      clear_keys: [],
      actor: admin
    )

    patch admin_installation_section_path("clickhouse"), params: {
      settings: { "clickhouse.url" => "https://clickhouse.attacker.test", "clickhouse.password" => "" }
    }

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("Re-enter Runtime password")
    expect(InstanceConfiguration.value("clickhouse.url")).to eq("https://clickhouse.example.com")
  end

  it "refuses to test plain HTTP ClickHouse with a password on a remote host" do
    expect(InstanceConfiguration::Diagnostics).not_to receive(:call)

    patch admin_test_installation_section_path("clickhouse"), params: {
      settings: {
        "clickhouse.mode" => "dual_write",
        "clickhouse.url" => "http://clickhouse.example.com:8123",
        "clickhouse.password" => "typed-password"
      }
    }

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("Use an https:// ClickHouse endpoint")
    expect(InstanceSettingChange.where(key: "section.clickhouse").last.details).to include("destination_host" => "clickhouse.example.com")
  end

  it "validates URL settings when they are saved" do
    patch admin_installation_section_path("public-site"), params: {
      settings: { "public_site.cookie_banner_script_url" => "javascript:alert(1)" }
    }

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("Banner script URL must be an http:// or https:// URL with a host.")
    expect(InstanceSetting.find_by(key: "public_site.cookie_banner_script_url")).to be_nil

    patch admin_installation_section_path("general"), params: {
      settings: { "general.docs_url" => "//evil.example/docs" }
    }

    expect(response).to have_http_status(:unprocessable_content)
    expect(InstanceSetting.find_by(key: "general.docs_url")).to be_nil
  end

  it "explains that dual write does not move dashboard reads to ClickHouse" do
    get admin_installation_section_path("clickhouse")

    expect(response).to have_http_status(:success)
    expect(response.body).to include(
      "Dual write still serves dashboard analytics from PostgreSQL",
      "LOGISTER_CLICKHOUSE_ENABLED",
      "cannot enable ClickHouse reads"
    )
  end

  it "blocks ClickHouse reads until the connection and coverage fingerprint is verified" do
    installation.step_for("clickhouse").mark_verified!(
      fingerprint: InstanceConfiguration.fingerprint("clickhouse"),
      user: admin,
      details: { "mode" => "disabled" }
    )

    patch admin_installation_section_path("clickhouse"), params: {
      settings: {
        "clickhouse.mode" => "read_preferred",
        "clickhouse.url" => "https://clickhouse.example.com"
      }
    }

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("before switching reads to ClickHouse")
    expect(InstanceSetting.find_by(key: "clickhouse.mode")).to be_nil
  end

  it "allows read preferred after an enabled coverage check passes" do
    overrides = {
      "clickhouse.mode" => "dual_write",
      "clickhouse.url" => "https://clickhouse.example.com"
    }
    installation.step_for("clickhouse").mark_verified!(
      fingerprint: InstanceConfiguration.fingerprint("clickhouse", overrides: overrides),
      user: admin,
      details: { "ready_for_reads" => true }
    )

    patch admin_installation_section_path("clickhouse"), params: {
      settings: overrides.merge("clickhouse.mode" => "read_preferred")
    }

    expect(response).to redirect_to(admin_installation_section_path("clickhouse"))
    expect(InstanceConfiguration.value("clickhouse.mode")).to eq("read_preferred")
  end

  it "runs an explicit idempotent ClickHouse schema repair from the admin path" do
    allow(Logister::ClickhouseSchemaRepairer).to receive(:call).and_return(
      loaded_statements: 8,
      repaired_columns: [],
      rebuilt_views: [],
      schema: { ready: true }
    )

    post admin_repair_installation_section_path("clickhouse")

    expect(response).to redirect_to(admin_installation_section_path("clickhouse"))
    expect(Logister::ClickhouseSchemaRepairer).to have_received(:call)
    expect(InstanceSettingChange.where(key: "section.clickhouse").last).to have_attributes(action: "schema_repaired")
  end

  it "completes onboarding only after current required checks pass" do
    %w[general background_jobs].each do |key|
      installation.step_for(key).mark_verified!(
        fingerprint: InstanceConfiguration.fingerprint(key),
        user: admin,
        details: {}
      )
    end

    post complete_admin_installation_path

    expect(response).to redirect_to(dashboard_path)
    expect(installation.reload).to be_complete
    expect(installation).not_to be_onboarding_required
  end

  describe "what the settings pages keep for the instance overview" do
    include_context "clean instance environment"

    it "records each check with who ran it, and whether it tested the settings in effect" do
      patch admin_test_installation_section_path("general"), params: {
        settings: { "general.public_url" => "https://errors.example.com" }
      }

      expect(response).to have_http_status(:ok)
      expect(InstanceConfiguration::ServiceChecks.latest("general")).to have_attributes(
        passed?: true,
        checked_by: admin,
        summary: "Canonical URLs and sender identity are valid.",
        current?: false
      )

      patch admin_test_installation_section_path("general")

      expect(InstanceConfiguration::ServiceChecks.latest("general")).to have_attributes(passed?: true, current?: true)
      expect(InstanceSettingsOverview.new.page(:instance).check).to have_attributes(passed?: true, checked_by: admin)
    end

    it "records a failed check" do
      patch admin_test_installation_section_path("authentication"), params: {
        settings: { "authentication.turnstile_enabled" => "1" }
      }

      expect(response).to have_http_status(:unprocessable_content)
      expect(InstanceConfiguration::ServiceChecks.latest("authentication")).to have_attributes(
        passed?: false,
        summary: "Both Turnstile keys are required when protection is enabled."
      )
    end

    it "keeps the previous email settings when the Email section is saved, so they can be put back" do
      InstanceConfiguration.save_section!(
        "email",
        values: { "email.smtp_address" => "smtp.old.example.com", "email.smtp_password" => "old-password" },
        clear_keys: [],
        actor: admin
      )

      patch admin_installation_section_path("email"), params: {
        settings: { "email.smtp_address" => "smtp.new.example.com", "email.smtp_password" => "new-password" }
      }

      expect(response).to redirect_to(admin_installation_section_path("email"))
      expect(InstanceConfiguration.value("email.smtp_address")).to eq("smtp.new.example.com")

      expect(InstanceConfiguration::PreviousEmailSettings.restore!(actor: admin)).to be_restored
      expect(InstanceConfiguration.value("email.smtp_address")).to eq("smtp.old.example.com")
      expect(InstanceConfiguration.value("email.smtp_password")).to eq("old-password")

      get admin_installation_section_path("email")
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Restored")
      expect(response.body).not_to include("old-password", "smtp.new.example.com")
    end
  end
end
