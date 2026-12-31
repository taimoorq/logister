# frozen_string_literal: true

require "rails_helper"

RSpec.describe InstanceConfiguration::ImmediateChange, type: :model do
  include_context "clean instance environment"

  before { allow(InstanceConfiguration::Runtime).to receive(:apply!) }

  def change(page, key, value)
    described_class.call(page: InstanceConfiguration::Pages.find!(page), key: key, value: value, actor: users(:one))
  end

  it "saves a choice and says what it means" do
    expect(change(:sign_up, "authentication.registration_mode", "closed")).to have_attributes(saved?: true, message: "Saved. The sign-up page is closed.")
    save_settings(:sign_up, { "authentication.registration_allowed_domains" => "example.com, example.org" })
    expect(change(:sign_up, "authentication.registration_mode", "allowed_domains").message).to eq("Saved. Only people at example.com or example.org can sign up.")
    expect(change(:sign_up, "authentication.registration_mode", "open").message).to eq("Saved. The sign-up page is open to anyone.")
  end

  it "says what has to be there first" do
    expect(change(:sign_up, "authentication.registration_mode", "allowed_domains").message).to include("Not saved. Add an email domain below")
    expect(change(:sign_up, "authentication.turnstile_enabled", "1").message).to include("Not saved. Add the site key and the secret key below")
    expect(change(:archive_storage, "archive_storage.service", "s3").message).to include("Not saved. Choose a bucket first.")
    expect(InstanceSetting.where.not(key: "authentication.registration_allowed_domains")).to be_empty
  end

  it "refuses a value that isn't an option, a setting with its own task and one the environment controls" do
    expect(change(:sign_up, "authentication.registration_mode", "everyone").message).to eq("Not saved. Choose one of the options.")
    expect(change(:analytics, "clickhouse.mode", "read_preferred").message).to include("has to be saved together with other fields")
    ENV["LOGISTER_REGISTRATION_MODE"] = "closed"
    expect(change(:sign_up, "authentication.registration_mode", "open").message).to eq("Not saved. Your deploy’s environment sets this with LOGISTER_REGISTRATION_MODE. Change it there.")
    expect(InstanceSetting.count).to eq(0)
  end
end
