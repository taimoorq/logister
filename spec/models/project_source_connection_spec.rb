# frozen_string_literal: true

require "rails_helper"

RSpec.describe ProjectSourceConnection do
  let(:project) { create(:project) }
  let(:connection) { described_class.new(project: project, user: project.user) }

  def app_configured(value)
    allow(Logister::GithubAppConfig).to receive(:configured?).and_return(value)
  end

  def connect(installation: create(:github_installation), **attributes)
    create(:project_source_repository, project: project, github_installation: installation, github_repository: create(:github_repository, github_installation: installation), **attributes)
  end

  it "is unavailable without a GitHub App, and not connected with one" do
    app_configured(false)
    expect(connection.state).to eq(:unavailable)

    app_configured(true)
    expect(described_class.new(project: project, user: project.user).state).to eq(:not_connected)
  end

  it "is blocked when any repository that should be read cannot be" do
    app_configured(true)
    connect
    expect(connection.state).to eq(:connected)

    connect(installation: create(:github_installation, active: false))
    expect(described_class.new(project: project, user: project.user).state).to eq(:blocked)
  end

  it "does not count a repository someone turned off as blocked" do
    app_configured(true)
    connect(enabled: false)
    expect(connection.state).to eq(:off)
  end

  it "blocks every repository when the instance loses its GitHub App" do
    connect
    app_configured(false)
    expect(connection.state).to eq(:blocked)
  end

  it "offers only accounts the project has or the person installed" do
    linked = create(:github_installation)
    create(:project_github_installation, project: project, github_installation: linked)
    own = create(:github_installation, installed_by: project.user)
    foreign = create(:github_installation)

    expect(connection.choices.map(&:uuid)).to eq([ linked.uuid, own.uuid ])
    expect(connection.choice(own.uuid)).not_to be_linked
    expect(connection.choice(foreign.uuid)).to be_nil
  end
end
