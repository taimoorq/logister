# frozen_string_literal: true

require "rails_helper"

RSpec.describe Logister::SelfMonitoringStatus, type: :model do
  let(:admin) { create(:user, application_admin: true) }
  let(:project) { create(:project, :ruby, user: admin) }
  let(:installation) { Installation.current }

  before do
    allow(InstanceConfiguration::Runtime).to receive(:apply!)
    Logister::SelfMonitoringConnector.call(project: project, actor: admin, installation: installation)
    installation.reload
  end

  it "has nothing to report while the connection works" do
    status = described_class.new(installation: installation)

    expect(status).to be_connected
    expect(status.issues).to be_empty
  end

  {
    "its key was revoked" => ->(installation) { installation.self_monitoring_api_key.revoke! },
    "its project was archived" => ->(installation) { installation.self_monitoring_project.update!(archived_at: Time.current) }
  }.each do |reason, break_connection|
    it "reports a problem for the chosen project once #{reason}" do
      break_connection.call(installation)
      status = described_class.new(installation: installation.reload)

      expect(status).to be_linked
      expect(status).not_to be_connected
      expect(status.issues).to eq([ "The effective self-monitoring API key does not belong to this project." ])
    end
  end
end
