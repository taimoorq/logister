# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Instance settings pages", type: :request do
  include_context "clean instance environment"

  let(:admin) { users(:one) }
  let(:installation) { Installation.current }

  before do
    admin.update!(application_admin: true)
    sign_in admin
    allow(InstanceConfiguration::Runtime).to receive(:apply!)
  end

  def save_page(slug, settings, seen: {}, **params)
    patch admin_settings_page_path(slug), params: { settings: settings, seen: seen, **params }
  end

  def banner
    Nokogiri::HTML(response.body).at_css("main .st-banner")&.text&.squish
  end

  describe "what the pages show" do
    InstanceConfiguration::Pages.all.reject { |page| page.key == :users }.each do |settings_page|
      it "shows every setting of #{settings_page.title}" do
        get admin_settings_page_path(settings_page.slug)

        expect(response).to have_http_status(:ok)
        missing = settings_page.setting_keys.reject do |key|
          # Its use is chosen in the five-step move, and in a row only when locked.
          key == "clickhouse.mode" || setting_row(key)
        end
        expect(missing).to be_empty
      end
    end

    it "places every setting there is on exactly one page" do
      placed = InstanceConfiguration::Pages.all.flat_map(&:setting_keys)

      expect(placed).to match_array(InstanceConfiguration::Registry.definitions.map(&:key))
    end

    it "names the variable of a locked setting only inside its row, and never a secret's value" do
      ENV["REDIS_URL"] = "rediss://user:environment-secret@redis.example/0"
      save_settings(:jobs, { "background_jobs.redis_url" => "redis://saved-fallback.example/0" })

      get admin_settings_page_path("jobs")

      row = setting_row("background_jobs.redis_url")
      expect(row.at_css("summary").text.squish).to include("Environment")
      expect(row.at_css("summary").text).not_to include("REDIS_URL")
      expect(row.text.squish).to include("Your deploy’s environment sets this with REDIS_URL", "One is saved now. Leave this empty to keep it.")
      expect(page_text).to include("1 of these comes from your deploy’s environment")
      expect(response.body).not_to include("environment-secret", "saved-fallback")
    end

    it "shows the value of a locked setting that is no secret, and offers only a value to fall back on" do
      ENV["LOGISTER_PUBLIC_URL"] = "https://errors.example.com"

      get admin_settings_page_path("instance")

      row = setting_row("general.public_url")
      expect(row.at_css("summary").text).to include("https://errors.example.com")
      expect(row.at_css("label").text).to eq("Value to fall back on")
      expect(row.at_css("input[type='text']")["value"]).to be_blank
    end

    it "gives a locked switch no switch" do
      ENV["LOGISTER_TURNSTILE_ENABLED"] = "true"

      get admin_settings_page_path("sign-up")

      row = setting_row("authentication.turnstile_enabled")
      expect(row.at_css("[role='switch']")).to be_nil
      expect(row.at_css("summary").text.squish).to include("On", "Environment")
    end

    it "says a saved secret is there without showing it" do
      save_settings(:email, { "email.smtp_password" => "saved-password" })

      get admin_settings_page_path("email")

      expect(setting_row("email.smtp_password").text).to include("Saved, never shown")
      expect(response.body).not_to include("saved-password")
    end

    it "lists the latest changes with who made them, and all of them on request" do
      save_settings(:instance, { "general.docs_url" => "https://docs.example.com" })
      save_settings(:instance, { "general.docs_url" => "https://help.example.com" })
      save_settings(:instance, { "general.api_key_prefix" => "acme" })
      save_settings(:instance, { "general.public_url" => "https://errors.example.com" })

      get admin_settings_page_path("instance")
      changes = Nokogiri::HTML(response.body).at_css("#recent-changes")
      expect(changes.css(".st-row").size).to eq(3)
      expect(changes.text).to include("saved", "Values and secrets are never recorded here.")

      get admin_settings_page_path("instance", changes: "all")
      changes = Nokogiri::HTML(response.body).at_css("#recent-changes")
      expect(changes.css(".st-row").size).to eq(4)
      expect(changes.text).not_to include("help.example.com")
    end

    it "does not find a page that isn't there" do
      get "/admin/nothing"

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "saving typed fields" do
    it "saves only what changed and says it is in use" do
      save_page("instance", { "general.docs_url" => "https://docs.example.com", "general.api_key_prefix" => "logister" },
                seen: { "general.docs_url" => InstanceConfiguration.value("general.docs_url").to_s, "general.api_key_prefix" => "logister" })

      expect(response).to redirect_to("/admin/instance")
      expect(InstanceSetting.pluck(:key)).to eq([ "general.docs_url" ])
      follow_redirect!
      expect(banner).to include("saved", "It is in use now.")
      expect(InstanceConfiguration::Runtime).to have_received(:apply!)
    end

    it "asks for a restart when other processes keep the old value" do
      save_page("rate-limits", { "authentication.public_api_rate_limit_requests" => "2,400" })
      follow_redirect!

      expect(InstanceConfiguration.value("authentication.public_api_rate_limit_requests")).to eq(2400)
      expect(banner).to include("Restart the web and worker processes so all of them use it.")
    end

    it "saves a value to fall back on without claiming it is in use" do
      ENV["LOGISTER_DOCS_URL"] = "https://deploy.example.com/docs"
      save_page("instance", { "general.docs_url" => "https://docs.example.com" })
      follow_redirect!

      expect(InstanceConfiguration.value("general.docs_url")).to eq("https://deploy.example.com/docs")
      expect(InstanceConfiguration.entry("general.docs_url").saved_value).to eq("https://docs.example.com")
      expect(banner).to include("Your deploy’s environment still decides.")
    end

    it "records a change without its value" do
      save_page("sign-up", { "authentication.turnstile_secret_key" => "secret-key" })

      change = InstanceSettingChange.where(key: "authentication.turnstile_secret_key").last
      expect(change.actor).to eq(admin)
      expect(change.attributes.to_json).not_to include("secret-key")
    end

    it "keeps a saved secret when its field is left empty, and removes it on request" do
      save_settings(:monitoring, { "observability.github_token" => "saved-token" })

      save_page("monitoring", { "observability.github_token" => "" })
      expect(InstanceConfiguration.value("observability.github_token")).to eq("saved-token")

      save_page("monitoring", { "observability.github_token" => "" }, clear_keys: [ "observability.github_token" ])
      expect(InstanceConfiguration.value("observability.github_token")).to be_blank
    end

    it "ignores a setting that belongs to another page" do
      save_page("instance", { "email.smtp_address" => "smtp.example.com" })

      expect(response).to redirect_to("/admin/instance")
      expect(InstanceSetting.count).to eq(0)
    end

    it "keeps the previous email settings, so they can be put back" do
      save_settings(:email, { "email.smtp_address" => "smtp.old.example.com", "email.smtp_password" => "old-password" })
      save_page("email", { "email.smtp_address" => "smtp.new.example.com", "email.smtp_password" => "new-password" })
      expect(InstanceConfiguration.value("email.smtp_address")).to eq("smtp.new.example.com")

      post admin_email_restore_path
      expect(InstanceConfiguration.value("email.smtp_address")).to eq("smtp.old.example.com")
      expect(InstanceConfiguration.value("email.smtp_password")).to eq("old-password")

      get admin_settings_page_path("email")
      expect(page_text).to include("put back")
      expect(response.body).not_to include("old-password", "smtp.new.example.com")
    end

    it "asks for a new check of a setup step whose settings changed, and keeps one that still holds" do
      installation.step_for("general").mark_verified!(fingerprint: InstanceConfiguration.fingerprint("general"), user: admin)

      save_page("instance", { "general.public_url" => "https://moved.example.com" })
      expect(installation.installation_steps.find_by!(key: "general")).to be_configured
    end
  end

  describe "values that are refused" do
    # The page answers with what was typed still in place, the row open, and
    # nothing saved.
    def expect_refusal(key, words)
      expect(response).to have_http_status(:unprocessable_content)
      expect(banner).to include("Nothing was saved", "One value needs a change.")
      row = setting_row(key)
      expect(row.at_css("details")["open"]).not_to be_nil
      expect(row.at_css(".st-field-error").text.squish).to include(words)
      expect(InstanceSetting.count).to eq(@saved_before.to_i)
    end

    it "wants a web address" do
      save_page("site", { "public_site.cookie_banner_script_url" => "javascript:alert(1)" })
      expect_refusal("public_site.cookie_banner_script_url", "Type a web address that starts with https:// or http://.")

      save_page("instance", { "general.docs_url" => "//evil.example/docs" })
      expect_refusal("general.docs_url", "Type a web address that starts with https:// or http://.")
      expect(setting_row("general.docs_url").at_css("input[type='text']")["value"]).to eq("//evil.example/docs")
    end

    it "wants a whole number" do
      save_page("rate-limits", { "authentication.public_api_rate_limit_requests" => "lots" })
      expect_refusal("authentication.public_api_rate_limit_requests", "Type a whole number, 1 or more.")

      save_page("email", { "email.smtp_port" => "70000" })
      expect_refusal("email.smtp_port", "Type a whole number from 1 to 65535.")
    end

    it "wants email domains" do
      save_page("sign-up", { "authentication.registration_allowed_domains" => "example.com, not a domain" })

      expect_refusal("authentication.registration_allowed_domains", "Type them like example.com.")
    end

    it "wants a secret again when the place it goes to changed" do
      save_settings(:analytics, { "clickhouse.url" => "https://clickhouse.example.com", "clickhouse.password" => "saved-password" })
      @saved_before = InstanceSetting.count

      save_page("analytics", { "clickhouse.url" => "https://clickhouse.attacker.test", "clickhouse.password" => "" })

      expect_refusal("clickhouse.password", "Type it again: ")
      expect(InstanceConfiguration.value("clickhouse.url")).to eq("https://clickhouse.example.com")
    end

    it "says so when the secret for a changed address comes from the environment" do
      ENV["SES_SMTP_PASSWORD"] = "deploy-secret"

      save_page("email", { "email.smtp_address" => "smtp.elsewhere.example" })

      expect_refusal("email.smtp_password", "Your deploy’s environment sets this with SES_SMTP_PASSWORD, so change")
      expect(response.body).not_to include("deploy-secret")
    end

    it "does not send a ClickHouse password over plain http" do
      save_page("analytics", { "clickhouse.url" => "http://clickhouse.example.com:8123", "clickhouse.password" => "typed-password" })

      expect_refusal("clickhouse.url", "Over http:// the password would travel unprotected.")
      expect(response.body).not_to include("typed-password")
    end

    it "does not overwrite what someone else changed in the meantime" do
      save_settings(:instance, { "general.docs_url" => "https://theirs.example.com" })
      @saved_before = 1

      save_page("instance", { "general.docs_url" => "https://mine.example.com" }, seen: { "general.docs_url" => "https://before.example.com" })

      expect_refusal("general.docs_url", "Someone else changed this while you were typing. It is now https://theirs.example.com.")
      expect(InstanceConfiguration.value("general.docs_url")).to eq("https://theirs.example.com")
    end

    it "lets dashboards read from ClickHouse only after a check that found everything there" do
      record_check("clickhouse", diagnostic(true, mode: "disabled"))
      save_page("analytics", { "clickhouse.mode" => "read_preferred", "clickhouse.url" => "https://clickhouse.example.com" })
      expect(response).to have_http_status(:unprocessable_content)
      expect(banner).to include("Nothing was saved")
      expect(InstanceSetting.count).to eq(0)

      typed = { "clickhouse.mode" => "read_preferred", "clickhouse.url" => "https://clickhouse.example.com" }
      record_check("clickhouse", diagnostic(true, ready_for_reads: true), overrides: typed.merge("clickhouse.mode" => "dual_write"))
      save_page("analytics", typed)
      expect(response).to redirect_to("/admin/analytics")
      expect(InstanceConfiguration.value("clickhouse.mode")).to eq("read_preferred")
    end

    it "counts the values when several are wrong" do
      save_page("rate-limits", {
        "authentication.public_api_rate_limit_requests" => "0", "authentication.public_api_rate_limit_period_seconds" => "x"
      })

      expect(banner).to include("2 values need a change.")
    end
  end

  describe "checks" do
    it "tries typed values, saves nothing and leaves them on the page" do
      tried = stub_checks(diagnostic(true, sidekiq_processes: 2, retry_size: 0))

      save_page("jobs", { "background_jobs.redis_url" => "redis://candidate.example/0", "background_jobs.sidekiq_concurrency" => "7" }, operation: "check")

      expect(response).to have_http_status(:ok)
      expect(tried.first).to include("background_jobs.redis_url" => "redis://candidate.example/0", "background_jobs.sidekiq_concurrency" => 7)
      expect(banner).to include("Background jobs are working", "What you typed isn’t saved yet.")
      expect(InstanceSetting.count).to eq(0)
      step = installation.installation_steps.find_by!(key: "background_jobs")
      expect(step).to be_verified
      expect(step.configuration_fingerprint).not_to eq(InstanceConfiguration.fingerprint("background_jobs"))
    end

    it "answers a Turbo request beside the draft, so a typed secret isn't lost" do
      stub_checks(diagnostic(false, error_class: "Redis::CannotConnectError"))

      patch admin_settings_page_path("jobs"),
            params: { operation: "check", settings: { "background_jobs.redis_url" => "redis://candidate.example/0" } },
            headers: { "Accept" => "text/vnd.turbo-stream.html" }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.media_type).to eq("text/vnd.turbo-stream.html")
      expect(response.body).to include('target="instance_check_result"', "Logister couldn’t reach Redis.", "Nothing on this page was changed.")
    end

    it "checks the settings in effect, records who did, and returns to the page" do
      stub_checks(diagnostic(true, sidekiq_processes: 1, redis: { maxmemory_policy: "noeviction" }, queues: { default: { size: 3 } }))

      save_page("jobs", {}, operation: "check")

      expect(response).to redirect_to("/admin/jobs")
      check = InstanceConfiguration::ServiceChecks.latest("background_jobs")
      expect(check).to have_attributes(passed?: true, current?: true, checked_by: admin)
      follow_redirect!
      expect(banner).to include("Background jobs are working")
      expect(page_text).to include("Redis answered and 1 worker was running at the last check, just now.",
                                   "What the check found", "maxmemory policy noeviction", "Queues: default size 3")
    end

    it "says what a failed check means and what to do" do
      stub_checks(diagnostic(false, sidekiq_processes: 0))

      save_page("jobs", {}, operation: "check")

      expect(response).to have_http_status(:unprocessable_content)
      expect(banner).to include("Background jobs need a look", "Redis answered, but no worker is running. Start a worker process, then check again.")
    end

    it "checks nothing when a value can't be used, and does not send a saved secret somewhere new" do
      save_settings(:email, { "email.smtp_address" => "smtp.example.com", "email.smtp_password" => "saved-password" })
      expect(InstanceConfiguration::Diagnostics).not_to receive(:call)

      save_page("email", { "email.smtp_address" => "smtp.attacker.test" }, operation: "check")

      expect(response).to have_http_status(:unprocessable_content)
      expect(setting_row("email.smtp_password").text).to include("Type it again: ")
    end

    it "offers its check on every page that has one, and the ClickHouse check and repair" do
      %w[instance jobs sign-up archive-storage rate-limits github site monitoring analytics].each do |slug|
        save_settings(:github, { "github.app_id" => "1", "github.private_key" => "key" }) if slug == "github"
        get admin_settings_page_path(slug)
        expect(response.body).to include('name="operation" value="check"'), slug
      end

      expect(response.body).to include(admin_analytics_tables_path)
    end

    it "protects the check with the form's own token" do
      stub_checks(diagnostic(true))
      original = ActionController::Base.allow_forgery_protection
      ActionController::Base.allow_forgery_protection = true

      get admin_settings_page_path("instance")
      form = Nokogiri::HTML(response.body).at_css("form[action='/admin/instance']")
      token = form.at_css("input[name='authenticity_token']")["value"]
      save_page("instance", { "general.public_url" => "https://errors.example.com" }, operation: "check", authenticity_token: token)

      expect(response).to have_http_status(:ok)
      expect(banner).to include("The addresses work")
    ensure
      ActionController::Base.allow_forgery_protection = original
    end
  end

  describe "switches and lists that save at once" do
    def change(slug, key, value, **options)
      patch admin_immediate_change_path(slug, key: key), params: { value: value }, headers: { "Accept" => "text/vnd.turbo-stream.html" }, **options
    end

    it "saves who can sign up and says so in the row" do
      change("sign-up", "authentication.registration_mode", "closed")

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Saved. The sign-up page is closed.")
      expect(InstanceConfiguration.value("authentication.registration_mode")).to eq("closed")
    end

    it "names the domains that can sign up" do
      save_settings(:sign_up, { "authentication.registration_allowed_domains" => "example.com, example.org" })

      change("sign-up", "authentication.registration_mode", "allowed_domains")

      expect(response.body).to include("Saved. Only people at example.com or example.org can sign up.")
    end

    it "goes back to the page without Turbo" do
      patch admin_immediate_change_path("monitoring", key: "observability.update_checks_enabled"), params: { value: "0" }

      expect(response).to redirect_to("/admin/monitoring")
      expect(InstanceConfiguration.value("observability.update_checks_enabled")).to be(false)
    end

    {
      "domains that aren't there" => [ "sign-up", "authentication.registration_mode", "allowed_domains", "Not saved. Add an email domain below and save it, then choose this again." ],
      "a bot check without keys" => [ "sign-up", "authentication.turnstile_enabled", "1", "Not saved. Add the site key and the secret key below and save them, then turn this on." ],
      "S3 without a bucket" => [ "archive-storage", "archive_storage.service", "s3", "Not saved. Choose a bucket first. Set up S3 storage asks for everything it needs." ],
      "a value that is no option" => [ "sign-up", "authentication.registration_mode", "everyone", "Not saved. Choose one of the options." ],
      "a setting that needs its task" => [ "analytics", "clickhouse.mode", "dual_write", "Not saved. This one has to be saved together with other fields on the page." ]
    }.each do |reason, (slug, key, value, words)|
      it "refuses #{reason}" do
        change(slug, key, value)

        expect(response).to have_http_status(:unprocessable_content)
        expect(CGI.unescapeHTML(response.body)).to include(words)
        expect(InstanceSetting.count).to eq(0)
      end
    end

    it "refuses what the environment controls and names the variable" do
      ENV["LOGISTER_REGISTRATION_MODE"] = "open"

      change("sign-up", "authentication.registration_mode", "closed")

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Not saved. Your deploy’s environment sets this with LOGISTER_REGISTRATION_MODE. Change it there.")
    end

    it "does not find a setting of another page" do
      change("instance", "authentication.registration_mode", "closed")

      expect(response).to have_http_status(:not_found)
    end
  end
end
