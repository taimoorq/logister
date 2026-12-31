# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Instance settings overview", type: :request do
  include_context "clean instance environment"

  let(:admin) { users(:one) }

  before do
    admin.update!(application_admin: true)
    sign_in admin
  end

  def rows
    Nokogiri::HTML(response.body).css("main .st-row-link").to_h { |row| [ row["href"], row.text.squish ] }
  end

  it "lists every page with its value and links to it" do
    get admin_root_path

    expect(response).to have_http_status(:ok)
    paths = InstanceConfiguration::Pages.all.map { |page| page.key == :users ? admin_users_path : admin_settings_page_path(page.slug) }
    expect(rows.keys).to match_array(paths)
    expect(rows[admin_users_path]).to include("Users", "#{User.count} people")
    expect(rows["/admin/rate-limits"]).to include("1,200 a minute per key")
    expect(page_text).to include("marks a setting that your deploy’s environment controls")
  end

  it "reports email as working when the environment configures it, not as a step still to do" do
    ENV["SES_SMTP_USERNAME"] = "deploy-user"
    ENV["SES_SMTP_PASSWORD"] = "deploy-secret"
    record_check("email", diagnostic(true))

    get admin_root_path

    expect(rows["/admin/email"]).to include("Email", "Amazon SES", "Working")
    expect(page_text).not_to include("Pending")
    expect(response.body).not_to include("deploy-secret")
  end

  it "suggests one next step and links to its page" do
    record_check("background_jobs", diagnostic(true, sidekiq_processes: 1))
    save_settings(:email, { "email.smtp_username" => "user", "email.smtp_password" => "secret" })
    record_check("email", diagnostic(false, test_email: "not_sent"))

    get admin_root_path

    cards = Nokogiri::HTML(response.body).css(".st-next")
    expect(cards.size).to eq(1)
    expect(cards.first.at_css("a")["href"]).to eq("/admin/email")
  end

  it "marks the page that needs a look in the navigation" do
    save_settings(:email, { "email.smtp_username" => "user", "email.smtp_password" => "secret" })
    record_check("email", diagnostic(false))

    get admin_root_path

    marked = Nokogiri::HTML(response.body).css("nav a").select { |link| link.at_css(".st-nav-attention") }
    expect(marked.map { |link| link["href"] }).to include("/admin/email")
  end

  it "claims an installation nobody has claimed for the administrator who opens it, without locking it" do
    Installation.delete_all

    get admin_root_path

    expect(Installation.current).to have_attributes(claimed_by_user: admin, completed_at: nil, onboarding_required: false)
    get dashboard_path
    expect(response).to have_http_status(:ok)
  end
end
