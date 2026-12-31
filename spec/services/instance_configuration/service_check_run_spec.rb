# frozen_string_literal: true

require "rails_helper"

RSpec.describe InstanceConfiguration::ServiceCheckRun, type: :model do
  include_context "clean instance environment"

  let(:admin) { users(:one) }

  before { allow(InstanceConfiguration::Runtime).to receive(:apply!) }

  it "tries typed values on top of the settings in effect and saves none of them" do
    save_settings(:email, { "email.smtp_username" => "user", "email.smtp_password" => "saved-password" })
    tried = stub_checks(diagnostic(true))

    outcome = described_class.call("email", actor: admin, values: { "email.smtp_username" => "typed", "email.smtp_password" => "typed-password", "github.app_id" => "9" })

    expect(tried.first).to include("email.smtp_username" => "typed", "email.smtp_password" => "typed-password")
    expect(tried.first).not_to have_key("github.app_id")
    expect(outcome).to be_passed
    expect(outcome).not_to be_saved
    expect(InstanceConfiguration.value("email.smtp_username")).to eq("user")
    expect(InstanceConfiguration::ServiceChecks.latest("email")).not_to be_current
    expect(InstanceSettingChange.pluck(:details).to_json).not_to include("typed-password", "saved-password")
  end

  it "counts for the settings in effect when nothing else was typed" do
    stub_checks(diagnostic(true))

    expect(described_class.call("background_jobs", actor: admin)).to be_saved
    expect(InstanceConfiguration::ServiceChecks.latest("background_jobs")).to be_current
    expect(Installation.current.step_for("background_jobs")).to be_verified
  end

  it "does not try values that are refused" do
    expect(InstanceConfiguration::Diagnostics).not_to receive(:call)

    outcome = described_class.call("general", actor: admin, values: { "general.public_url" => "nowhere" })

    expect(outcome).to be_refused
    expect(outcome).not_to be_passed
    expect(InstanceConfiguration::ServiceChecks.latest("general")).to be_failed
  end

  it "keeps a setup step that passed when a later try fails" do
    stub_checks(diagnostic(true))
    described_class.call("background_jobs", actor: admin)
    stub_checks(diagnostic(false, sidekiq_processes: 0))
    described_class.call("background_jobs", actor: admin, values: { "background_jobs.redis_url" => "redis://typed.example.com" })

    expect(Installation.current.step_for("background_jobs")).to be_verified
  end
end
