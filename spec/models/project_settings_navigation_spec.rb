# frozen_string_literal: true

require "rails_helper"

RSpec.describe ProjectSettingsNavigation, type: :model do
  let(:owner) { create(:user) }
  let(:project) { create(:project, user: owner) }

  def navigation(user, for_project: project, app_admin: false)
    described_class.new(project: for_project, user: user, app_admin: app_admin)
  end

  def person(role)
    create(:user).tap { |user| create(:project_membership, project: project, user: user, role: role) }
  end

  it "gives each role the pages it may open" do
    managing = %i[general people keys source links data notifications]

    expect(navigation(owner).pages.map(&:key)).to eq(managing)
    expect(navigation(person(:admin)).pages.map(&:key)).to eq(managing)
    expect(navigation(person(:viewer)).pages.map(&:key)).to eq(%i[general notifications])
    expect(navigation(create(:user), app_admin: true).pages.map(&:key)).to eq(%i[general notifications limits])
  end

  it "adds the page of the project type's store under its own name" do
    ios = create(:project, :ios, user: owner)

    expect(navigation(owner, for_project: ios).page(:store).title).to eq("App Store")
    expect(navigation(owner).page?(:store)).to be(false)
  end

  it "finds the page an old section became, or General when the person may not open it" do
    expect(navigation(owner).page_for_section("team")).to eq(:people)
    expect(navigation(owner).page_for_section("danger")).to eq(:general)
    expect(navigation(owner).page_for_section("admin")).to eq(:general)
    expect(navigation(owner).page_for_section(nil)).to eq(:general)
    expect(navigation(person(:viewer)).page_for_section("team")).to eq(:general)
  end

  it "has an address for every page" do
    routes = Rails.application.routes.url_helpers
    subject = navigation(owner)

    expect(subject.path_for(:data, anchor: "retention")).to eq("#{routes.settings_project_path(project)}/data#retention")
    described_class::PAGES.each { |page| expect(subject.path_for(page.fetch(:key))).to start_with(subject.overview_path) }
  end

  it "asks the database only for the person's role" do
    admin = person(:admin)
    subject = navigation(admin, for_project: Project.find(project.id))
    queries = 0
    counter = ->(*, payload) { queries += 1 unless payload[:name].in?([ "SCHEMA", "TRANSACTION" ]) }

    ActiveSupport::Notifications.subscribed(counter, "sql.active_record") { subject.frame(current: :people) }

    expect(queries).to be <= 1
  end
end
