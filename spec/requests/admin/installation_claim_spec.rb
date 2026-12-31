# frozen_string_literal: true

require "rails_helper"

# An installation nobody has claimed yet belongs to the first administrator who
# opens its settings. A self-monitoring key that stopped working must not get in
# the way: the page where it is replaced is one of those settings.
RSpec.describe "Claiming an installation", type: :request do
  let(:admin) { users(:one) }
  let(:installation) { Installation.current }

  before do
    allow(InstanceConfiguration::Runtime).to receive(:apply!)
    admin.update!(application_admin: true)
    Logister::SelfMonitoringConnector.call(project: projects(:one), actor: admin)
    installation.self_monitoring_api_key.revoke!
  end

  def open_page(path)
    get path
    follow_redirect! while response.redirect?
  end

  context "with a revoked self-monitoring key" do
    before { sign_in admin }

    it "happens when an administrator opens the settings overview" do
      expect(installation).not_to be_claimed

      open_page admin_installation_path

      expect(response).to have_http_status(:ok)
      expect(installation.reload.claimed_by_user).to eq(admin)
    end

    it "happens when an administrator opens the self-monitoring page, which still names the project" do
      expect(installation).not_to be_claimed

      open_page admin_installation_section_path("observability")

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(projects(:one).name)
      expect(installation.reload.claimed_by_user).to eq(admin)
    end
  end

  context "with a revoked self-monitoring key and a one-time setup token" do
    around do |example|
      original = ENV["LOGISTER_SETUP_TOKEN"]
      ENV["LOGISTER_SETUP_TOKEN"] = "a-long-one-time-setup-token"
      example.run
    ensure
      ENV["LOGISTER_SETUP_TOKEN"] = original
    end

    it "happens when the first administrator account is created" do
      post instance_setup_path, params: {
        setup_token: "a-long-one-time-setup-token",
        user: {
          name: "Operator",
          email: "operator@example.com",
          password: "password1234",
          password_confirmation: "password1234"
        }
      }

      expect(response).to have_http_status(:redirect)
      expect(installation.reload.claimed_by_user).to eq(User.find_by!(email: "operator@example.com"))
    end
  end
end
