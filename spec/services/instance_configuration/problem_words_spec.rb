# frozen_string_literal: true

require "rails_helper"

RSpec.describe InstanceConfiguration::ProblemWords, type: :model do
  include_context "clean instance environment"

  def messages(section, values)
    described_class.by_setting(InstanceConfiguration::CandidateCheck.call(section, values: values).problems)
  end

  it "says what to type instead" do
    expect(messages("general", { "general.public_url" => "errors.example.com" })).to eq("general.public_url" => "Type a web address that starts with https:// or http://.")
    expect(messages("authentication", { "authentication.registration_allowed_domains" => "example.com, not a domain" }).values.first).to end_with("Type them like example.com.")
    expect(messages("authentication", { "authentication.registration_mode" => "allowed_domains", "authentication.registration_allowed_domains" => "" }).values)
      .to include("Type at least one email domain, such as example.com.")
    expect(messages("clickhouse", { "clickhouse.url" => "http://clickhouse.example.com", "clickhouse.password" => "secret" }).values.join).to include("Use an address that starts with https://.")
  end

  it "asks for a saved secret again when it would go somewhere new" do
    save_settings(:email, { "email.smtp_address" => "smtp.example.com", "email.smtp_username" => "user", "email.smtp_password" => "secret" })

    expect(messages("email", { "email.smtp_address" => "smtp.other.example.com" }))
      .to eq("email.smtp_password" => "Type it again: the SMTP server changed, and a saved secret only goes where it was saved for.")
  end

  it "names the variable when the secret comes from the environment" do
    ENV["SES_SMTP_PASSWORD"] = "environment-secret"

    message = messages("email", { "email.smtp_address" => "smtp.other.example.com" }).fetch("email.smtp_password")
    expect(message).to include("SES_SMTP_PASSWORD", "the SMTP server")
    expect(message).not_to include("environment-secret")
  end

  it "checks one typed number" do
    expect(described_class.number_problem("email.smtp_port", "70000")).to eq("Type a whole number from 1 to 65535.")
    expect(described_class.number_problem("email.open_timeout", "0")).to eq("Type a whole number, 1 or more.")
    expect(described_class.number_problem("email.open_timeout", "ten")).to eq("Type a whole number, 1 or more.")
    expect(described_class.number_problem("email.open_timeout", "1,200")).to be_nil
    expect(described_class.number_problem("email.open_timeout", "")).to be_nil
  end
end
