# frozen_string_literal: true

require "rails_helper"

RSpec.describe InstanceConfiguration::Wording, type: :model do
  include_context "clean instance environment"

  let(:definitions) { InstanceConfiguration::Registry.definitions }

  def value(key)
    described_class.value(InstanceConfiguration.entry(key))
  end

  it "has words for every setting, and only for settings that exist" do
    expect(described_class::WORDS.keys).to match_array(definitions.map(&:key))
    expect(described_class::WORDS.values.map(&:title)).to all(be_present)
  end

  it "has words for every option of every list" do
    definitions.select { |definition| definition.type == :select }.each do |definition|
      expect(described_class.options(definition).map(&:last)).to match_array(definition.options.map { |_label, value| value.to_s }), definition.key
      expect(described_class.options(definition).map(&:first)).to all(be_present)
    end
  end

  it "never names an environment variable" do
    words = described_class::WORDS.values.flat_map { |entry| [ entry.title, entry.sub, entry.help, entry.default ] }.compact

    expect(words.grep(/\b(?:LOGISTER|SES|SIDEKIQ|REDIS|GITHUB)_[A-Z]/)).to be_empty
  end

  it "says a value the way a person reads it" do
    expect(value("authentication.public_api_rate_limit_requests")).to match(/\A[\d,]+ a minute\z|\A[\d,]+/)
    expect(value("email.starttls")).to eq("On")
    expect(value("email.smtp_address")).not_to be_blank
    expect(described_class.with_unit(1, "second")).to eq("1 second")
    expect(described_class.with_unit(2400, "second")).to eq("2,400 seconds")
  end

  it "only says whether a secret is there" do
    expect(value("email.smtp_password")).to eq("Not set")

    save_settings(:email, { "email.smtp_username" => "user", "email.smtp_password" => "stored-secret" })
    expect(value("email.smtp_password")).to eq("Saved, never shown")

    ENV["SES_SMTP_PASSWORD"] = "environment-secret"
    expect(value("email.smtp_password")).to eq("Set, never shown")
  end

  it "names settings inside a sentence without changing abbreviations" do
    expect(described_class.list(%w[email.smtp_address email.smtp_port email.smtp_username])).to eq("the SMTP server, the port and the username")
  end

  it "says how long ago something was, then on which day" do
    travel_to Time.zone.local(2026, 12, 30, 12) do
      {
        20.seconds => "just now", 1.minute => "1 minute ago", 59.minutes => "59 minutes ago", 1.hour => "1 hour ago",
        47.hours => "47 hours ago", 5.days => "on 25 December", 400.days => "on 25 November 2025"
      }.each { |time, words| expect(described_class.when_words(time.ago)).to eq(words) }
    end
  end
end
