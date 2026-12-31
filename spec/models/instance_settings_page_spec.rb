# frozen_string_literal: true

require "rails_helper"

RSpec.describe InstanceSettingsPage, type: :model do
  include_context "clean instance environment"

  def page(key)
    described_class.new(key)
  end

  it "places every setting of every page exactly once" do
    InstanceConfiguration::Pages.all.each do |entry|
      next if entry.setting_keys.empty?

      placed = page(entry.key).groups.flat_map(&:setting_keys) + page(entry.key).advanced_keys
      expect(placed + (entry.setting_keys & described_class::PLACED_BY_HAND)).to match_array(entry.setting_keys), entry.key.to_s
    end
  end

  it "opens every page with a sentence, whatever is set up" do
    InstanceConfiguration::Pages.all.reject { |entry| entry.key == :users }.each do |entry|
      expect(page(entry.key).lead).to match(/\A[A-Z].+[.?]\z/m), entry.key.to_s
    end
  end

  it "says who can sign up" do
    expect(page(:sign_up).lead).to include("Anyone can create an account")
    save_settings(:sign_up, { "authentication.registration_mode" => "allowed_domains", "authentication.registration_allowed_domains" => "example.com, example.org" })
    expect(page(:sign_up).lead).to include("Only people at example.com or example.org can create an account")
    save_settings(:sign_up, { "authentication.registration_mode" => "closed" })
    expect(page(:sign_up).lead).to eq("Nobody new can create an account. People who have one can still sign in.")
  end

  it "tells a check of these settings from one of earlier settings" do
    expect(page(:jobs).lead).to eq("Redis and the workers haven’t been checked yet.")
    record_check("background_jobs", diagnostic(true, sidekiq_processes: 1))
    expect(page(:jobs).lead).to eq("Redis answered and 1 worker was running at the last check, just now.")
    save_settings(:jobs, { "background_jobs.redis_url" => "redis://redis.example.com:6379/0" })
    expect(page(:jobs).lead).to eq("Redis and the workers haven’t been checked since these settings changed.")
  end

  it "lists recent changes in words, newest first, with who made them" do
    save_settings(:email, { "email.smtp_username" => "user", "email.smtp_password" => "secret" })
    record_check("email", diagnostic(false))

    changes = page(:email).changes(limit: 5)
    expect(changes.first).to have_attributes(title: "Check failed", actor: users(:one))
    expect(changes.map(&:title)).to include("Username saved", "Password saved")
    expect(page(:email).changes_count).to eq(3)
    expect(page(:email).changes(limit: 1).size).to eq(1)
  end

  it "shows what a check measured only while it is about these settings" do
    save_settings(:jobs, { "background_jobs.redis_url" => "redis://redis.example.com:6379/0" })
    stub_checks(diagnostic(true, sidekiq_processes: 2))
    InstanceConfiguration::ServiceCheckRun.call("background_jobs", actor: users(:one))

    expect(page(:jobs).check_details).to include("sidekiq_processes" => 2)
    save_settings(:jobs, { "background_jobs.redis_url" => "redis://other.example.com:6379/0" })
    expect(page(:jobs).check_details).to be_empty
  end
end
