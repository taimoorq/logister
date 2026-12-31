# frozen_string_literal: true

require "rails_helper"

# What a check found, and what to do about it. Email's words are here too.
RSpec.describe "The words of a check", type: :model do
  include_context "clean instance environment"

  def outcome(section, success, problems: [], saved: true, host: nil, **details)
    InstanceConfiguration::ServiceCheckRun::Outcome.new(
      section: section, result: diagnostic(success, summary: "Secret detail at db.internal", **details), problems: problems,
      fingerprint: "fingerprint", destination_host: host, saved: saved
    )
  end

  def words(...)
    InstanceConfiguration::CheckWords.new(outcome(...))
  end

  def email_words(...)
    InstanceConfiguration::EmailCheckWords.new(outcome("email", ...))
  end

  it "covers every service that has a check, passed and failed" do
    InstanceConfiguration::Pages.all.filter_map(&:check_section).each do |section|
      expect(words(section, true).title).to be_present, section
      expect(words(section, true).detail).to be_present, section
      next if section == "email"

      failed = words(section, false, error_class: "SomeError")
      expect(failed.title).to be_present, section
      expect(failed.detail).to end_with("Nothing on this page was changed."), section
      expect(failed.detail).not_to include("db.internal"), section
    end
  end

  it "says when what passed is typed and not saved yet" do
    expect(words("background_jobs", true, saved: false).detail).to end_with("What you typed isn’t saved yet.")
    expect(words("background_jobs", true).detail).not_to include("isn’t saved")
  end

  it "tells a missing worker from too few database connections" do
    expect(words("background_jobs", false, sidekiq_processes: 0).reason).to include("no worker is running")
    expect(words("background_jobs", false, sidekiq_processes: 2).reason).to include("fewer database connections")
  end

  it "tells the three ways ClickHouse can fall short" do
    expect(words("clickhouse", false, healthy: false).reason).to include("couldn’t get an answer from ClickHouse")
    expect(words("clickhouse", false, healthy: true, ready: false).reason).to include("tables are missing or don’t match")
    expect(words("clickhouse", false, healthy: true, ready: true)).to have_attributes(
      title: "ClickHouse doesn’t have every event yet", reason: a_string_including("Copy the history")
    )
  end

  it "says the GitHub App isn't set up when there was nothing to check" do
    expect(words("github", true, configured: false).title).to eq("The GitHub App isn’t set up")
  end

  it "names the field of a value that was refused" do
    problems = InstanceConfiguration::CandidateCheck.call("general", values: { "general.public_url" => "nowhere" }).problems

    expect(words("general", false, problems: problems)).to have_attributes(
      title: "Nothing was checked", reason: "Address of this Logister: Type a web address that starts with https:// or http://."
    )
  end

  it "sends a refused email sign-in back to that step and anything else to the server" do
    refused = email_words(false, error_class: "Net::SMTPAuthenticationError", smtp_status: 535)
    expect(refused).to have_attributes(step: :sign_in, title: "The server didn’t accept the username and password", reason: "The server answered with code 535.")

    unreachable = email_words(false, host: "smtp.example.com", error_class: "Net::OpenTimeout")
    expect(unreachable).to have_attributes(step: :server, title: "Logister couldn’t connect to smtp.example.com", reason: a_string_including("address and port"))

    expect(email_words(false, host: "smtp.example.com", error_class: "Net::SMTPServerBusy", smtp_status: 421).reason).to include("code 421")
  end
end
