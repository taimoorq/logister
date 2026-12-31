# frozen_string_literal: true

require "rails_helper"

RSpec.describe InstanceSettingsForm, type: :model do
  include_context "clean instance environment"

  before { allow(InstanceConfiguration::Runtime).to receive(:apply!) }

  def form(page, settings, seen: {}, clear_keys: [])
    described_class.new(
      page: InstanceConfiguration::Pages.find!(page), actor: users(:one),
      params: ActionController::Parameters.new(settings: settings, seen: seen, clear_keys: clear_keys)
    )
  end

  it "saves only what differs from what the page showed" do
    submitted = form(:rate_limits, { "authentication.public_api_rate_limit_requests" => "2,400", "authentication.public_api_rate_limit_period_seconds" => "60" })

    expect(submitted.save).to be(true)
    expect(submitted.saved_keys).to eq([ "authentication.public_api_rate_limit_requests" ])
    expect(InstanceSetting.pluck(:key)).to eq([ "authentication.public_api_rate_limit_requests" ])
    expect(InstanceConfiguration.value("authentication.public_api_rate_limit_requests")).to eq(2400)
    expect(submitted).to be_restart_needed
  end

  it "ignores settings of another page" do
    submitted = form(:rate_limits, { "github.app_id" => "9" })

    expect(submitted).not_to be_changed
    submitted.save
    expect(InstanceSetting.count).to eq(0)
  end

  it "does not overwrite what someone else saved in the meantime, once told" do
    save_settings(:instance, { "general.docs_url" => "https://docs.dana.example.com" })
    typed = { "general.docs_url" => "https://docs.sam.example.com" }
    stale = form(:instance, typed, seen: { "general.docs_url" => "https://logister.org/docs" })

    expect(stale.save).to be(false)
    expect(stale.errors["general.docs_url"]).to eq("Someone else changed this while you were typing. It is now https://docs.dana.example.com. Check it, then save again.")
    expect(InstanceConfiguration.value("general.docs_url")).to eq("https://docs.dana.example.com")
    expect(form(:instance, typed, seen: { "general.docs_url" => "https://docs.dana.example.com" }).save).to be(true)
  end

  it "keeps a saved secret when its field is left empty and removes it only on request" do
    save_settings(:email, { "email.smtp_username" => "user", "email.smtp_password" => "secret" })

    expect(form(:email, { "email.smtp_password" => "" })).not_to be_changed
    expect(form(:email, {}).field_value("email.smtp_password")).to eq("")
    expect(form(:email, { "email.smtp_password" => "" }, clear_keys: [ "email.smtp_password" ]).save).to be(true)
    expect(InstanceConfiguration.value("email.smtp_password")).to be_blank
  end

  it "says when a saved value is only used if the environment stops setting it" do
    ENV["LOGISTER_DOCS_URL"] = "https://docs.environment.example.com"
    submitted = form(:instance, { "general.docs_url" => "https://docs.example.com" }, seen: { "general.docs_url" => "" })

    expect(submitted.save).to be(true)
    expect(submitted).to be_only_fallbacks
    expect(submitted).not_to be_restart_needed
    expect(InstanceConfiguration.value("general.docs_url")).to eq("https://docs.environment.example.com")
  end

  it "keeps dashboards on a ClickHouse that passed its check" do
    save_settings(:analytics, { "clickhouse.url" => "https://one.example.com:8443", "clickhouse.mode" => "read_preferred" })

    moved = form(:analytics, { "clickhouse.url" => "https://two.example.com:8443" })
    expect(moved.save).to be(false)
    expect(moved.errors["clickhouse.url"]).to include("Press Check first, then save once it passes.")
  end

  it "asks first-run setup to check again only what changed" do
    installation = Installation.current
    %w[general background_jobs].each do |section|
      installation.step_for(section).mark_verified!(fingerprint: InstanceConfiguration.fingerprint(section), user: users(:one))
    end

    form(:instance, { "general.public_url" => "https://errors.example.com" }).save

    expect(installation.reload.step_for("general")).not_to be_verified
    expect(installation.step_for("background_jobs")).to be_verified
  end
end
