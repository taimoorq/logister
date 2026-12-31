# frozen_string_literal: true

require "rails_helper"

RSpec.describe InstanceConfiguration::Pages do
  def keys(page)
    described_class.find!(page).setting_keys
  end

  it "lists the pages in the order and groups the settings navigation uses" do
    expect(described_class.all.map { |page| [ page.group, page.title, page.slug ] }).to eq([
      [ "Essentials", "Instance", "instance" ],
      [ "Essentials", "Background jobs", "jobs" ],
      [ "People & access", "Users", "users" ],
      [ "People & access", "Sign-up & protection", "sign-up" ],
      [ "People & access", "Email", "email" ],
      [ "Data", "Analytics store", "analytics" ],
      [ "Data", "Archive storage", "archive-storage" ],
      [ "Data", "API rate limits", "rate-limits" ],
      [ "Connected to", "GitHub App", "github" ],
      [ "Operations", "Public site", "site" ],
      [ "Operations", "Self-monitoring & updates", "monitoring" ]
    ])
  end

  it "puts every registry setting on exactly one page" do
    placed = described_class.all.flat_map(&:setting_keys)

    expect(placed).to match_array(InstanceConfiguration::Registry.definitions.map(&:key))
  end

  it "moves the sender address from General to Email" do
    expect(keys(:email)).to include("general.email_from", "email.smtp_address", "email.smtp_password")
    expect(keys(:instance)).to eq(%w[general.public_url general.docs_url general.api_key_prefix])
    expect(described_class.find!(:email).section_keys).to match_array(%w[general email])
  end

  it "moves the four API rate limits from Authentication to their own page" do
    expect(keys(:rate_limits)).to eq(%w[
      authentication.public_api_rate_limit_requests
      authentication.public_api_rate_limit_period_seconds
      authentication.public_api_pre_auth_rate_limit_requests
      authentication.public_api_auth_failure_rate_limit_requests
    ])
    expect(keys(:sign_up)).to eq(%w[
      authentication.registration_mode
      authentication.registration_allowed_domains
      authentication.turnstile_enabled
      authentication.turnstile_site_key
      authentication.turnstile_secret_key
    ])
  end

  it "gives Users no settings and no check" do
    expect(described_class.find!(:users)).to have_attributes(setting_keys: [], check_section: nil)
  end

  it "finds a page by key or by address, and each old section's new page" do
    expect(described_class.find("archive-storage")).to eq(described_class.find(:archive_storage))
    expect(described_class.find("nope")).to be_nil
    expect { described_class.find!("nope") }.to raise_error(KeyError)

    pages = InstanceConfiguration::Registry.sections.to_h { |section| [ section.slug, described_class.for_section(section.slug).key ] }
    expect(pages).to eq(
      "general" => :instance, "background-jobs" => :jobs, "email" => :email, "clickhouse" => :analytics,
      "archive-storage" => :archive_storage, "github" => :github, "authentication" => :sign_up,
      "public-site" => :site, "observability" => :monitoring
    )
    expect(described_class.for_setting("general.email_from").key).to eq(:email)
  end
end
