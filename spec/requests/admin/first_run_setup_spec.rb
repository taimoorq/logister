# frozen_string_literal: true

require "rails_helper"

# What a newly claimed Logister asks for before it can be used.
RSpec.describe "First-run setup", type: :request do
  include_context "clean instance environment"

  let(:admin) { users(:one) }
  let(:installation) { Installation.current }

  before do
    admin.update!(application_admin: true)
    installation.update!(claimed_by_user: admin, claimed_at: Time.current, completed_at: nil, onboarding_required: true)
    sign_in admin
    allow(InstanceConfiguration::Runtime).to receive(:apply!)
  end

  def banner
    Nokogiri::HTML(response.body).at_css(".st-banner")&.text&.squish
  end

  def step(name, settings)
    patch admin_first_run_setup_step_path(name), params: { settings: settings }
  end

  it "keeps administrators here until it is finished, and lets them open the settings" do
    [ dashboard_path, projects_path, profile_path, admin_users_path ].each do |path|
      get path
      expect(response).to redirect_to("/admin/setup"), path
      expect(flash[:alert]).to eq("Finish the required installation checks before continuing.")
    end

    InstanceConfiguration::Pages.all.reject { |page| page.key == :users }.each do |page|
      get admin_settings_page_path(page.slug)
      expect(response).to have_http_status(:ok), page.slug
    end

    get admin_root_path
    expect(page_text).to include("Finish setting up this Logister", "Until then, every other page brings you back here.")
    expect(Nokogiri::HTML(response.body).at_css(".st-next a")["href"]).to eq("/admin/setup")
  end

  it "takes the address, then background jobs, and then opens Logister" do
    get admin_first_run_setup_path
    expect(response).to redirect_to("/admin/setup/address")

    step("address", { "general.public_url" => "https://errors.example.com" })
    expect(response).to redirect_to("/admin/setup/jobs")
    expect(InstanceConfiguration.value("general.public_url")).to eq("https://errors.example.com")

    tried = stub_checks(diagnostic(true, sidekiq_processes: 1))
    step("jobs", { "background_jobs.redis_url" => "redis://redis.example.com:6379/0" })
    expect(tried.first).to include("background_jobs.redis_url" => "redis://redis.example.com:6379/0")
    expect(response).to redirect_to("/admin/setup/done")
    expect(installation.reload).to be_complete

    follow_redirect!
    expect(page_text).to include("This Logister is ready", "Links in Logister start with https://errors.example.com.", "Set up email before you invite people.")
    get dashboard_path
    expect(response).to have_http_status(:ok)
  end

  it "says what to do when an address can't be used, and saves nothing" do
    step("address", { "general.public_url" => "errors.example.com" })

    expect(response).to have_http_status(:unprocessable_content)
    expect(Nokogiri::HTML(response.body).at_css("#setting_general_public_url_field_error").text).to include("Type a web address that starts with https:// or http://.")
    expect(InstanceSetting.count).to eq(0)
  end

  it "uses the Redis on this server unless another one is typed" do
    step("address", { "general.public_url" => "https://errors.example.com" })
    get admin_first_run_setup_step_path("jobs")
    expect(page_text).to include("Leave this empty to use Redis on this server.")
    expect(page_text).not_to include("One is saved.")

    tried = stub_checks(diagnostic(true, sidekiq_processes: 1))
    step("jobs", { "background_jobs.redis_url" => "" })
    expect(tried.first["background_jobs.redis_url"]).to eq("redis://127.0.0.1:6379/0")
    expect(installation.reload).to be_complete
  end

  it "says what to do when no worker is running, saves nothing and stays unfinished" do
    step("address", { "general.public_url" => "https://errors.example.com" })
    stub_checks(diagnostic(false, sidekiq_processes: 0))

    step("jobs", { "background_jobs.redis_url" => "redis://redis.example.com:6379/0" })

    expect(response).to have_http_status(:unprocessable_content)
    expect(banner).to include("Background jobs aren’t ready", "no worker is running. Start a worker process, then check again.", "Nothing was saved.")
    expect(InstanceSetting.where(key: "background_jobs.redis_url")).to be_empty
    expect(installation.reload).not_to be_complete
  end

  it "opens background jobs only after the address, and the finish only at the end" do
    get admin_first_run_setup_step_path("jobs")
    expect(response).to redirect_to("/admin/setup/address")

    get admin_first_run_setup_step_path("done")
    expect(response).to redirect_to("/admin/setup")
  end

  it "asks for the address again when it changed after its check" do
    step("address", { "general.public_url" => "https://errors.example.com" })
    patch admin_settings_page_path("instance"), params: { settings: { "general.public_url" => "https://moved.example.com" } }

    get admin_first_run_setup_path

    expect(response).to redirect_to("/admin/setup/address")
  end

  it "takes over checks that were already made on the settings pages" do
    installation.step_for("general").mark_verified!(fingerprint: InstanceConfiguration.fingerprint("general"), user: admin)

    get admin_first_run_setup_path

    expect(response).to redirect_to("/admin/setup/jobs")
  end

  it "is over once it is finished, and never asked of an instance that was running before" do
    installation.update!(completed_at: Time.current, onboarding_required: false)
    get admin_first_run_setup_path
    expect(response).to redirect_to("/admin")
    get admin_first_run_setup_step_path("address")
    expect(response).to redirect_to("/admin")
    step("address", { "general.public_url" => "https://errors.example.com" })
    expect(response).to redirect_to("/admin")
    expect(InstanceSetting.count).to eq(0)

    installation.update!(completed_at: nil, onboarding_required: false)
    get dashboard_path
    expect(response).to have_http_status(:ok)
  end
end
