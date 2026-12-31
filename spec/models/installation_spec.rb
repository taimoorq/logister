# frozen_string_literal: true

require "rails_helper"

RSpec.describe Installation, type: :model do
  let(:installation) { described_class.current }

  it "accepts one active Ruby self-monitoring project and its active API key" do
    project = create(:project, :ruby)
    api_key = create(:api_key, project: project)

    installation.assign_attributes(self_monitoring_project: project, self_monitoring_api_key: api_key)

    expect(installation).to be_valid
  end

  it "rejects non-Ruby and archived self-monitoring projects" do
    non_ruby = create(:project, :python)
    installation.self_monitoring_project = non_ruby

    expect(installation).not_to be_valid
    expect(installation.errors[:self_monitoring_project]).to include("must use the Ruby integration")

    archived = create(:project, :ruby, :archived)
    installation.self_monitoring_project = archived

    expect(installation).not_to be_valid
    expect(installation.errors[:self_monitoring_project]).to include("must be active")
  end

  it "rejects a key from a different project" do
    project = create(:project, :ruby)
    other_key = create(:api_key, project: create(:project, :ruby))
    installation.assign_attributes(self_monitoring_project: project, self_monitoring_api_key: other_key)

    expect(installation).not_to be_valid
    expect(installation.errors[:self_monitoring_api_key]).to include("must belong to the self-monitoring project")
  end

  it "rejects an API key without a selected project" do
    installation.self_monitoring_api_key = create(:api_key)

    expect(installation).not_to be_valid
    expect(installation.errors[:self_monitoring_api_key]).to include("requires a self-monitoring project")
  end

  it "rejects a revoked key" do
    project = create(:project, :ruby)
    revoked_key = create(:api_key, :revoked, project: project)
    installation.assign_attributes(self_monitoring_project: project, self_monitoring_api_key: revoked_key)

    expect(installation).not_to be_valid
    expect(installation.errors[:self_monitoring_api_key]).to include("must be active")
  end

  it "rejects a project that has not been saved yet and cannot be used" do
    installation.self_monitoring_project = build(:project, :python)

    expect(installation).not_to be_valid
    expect(installation.errors[:self_monitoring_project]).to include("must use the Ruby integration")
  end

  describe "a self-monitoring destination that stopped working after it was chosen" do
    let(:admin) { create(:user, application_admin: true) }
    let(:project) { create(:project, :ruby) }
    let(:api_key) { create(:api_key, project: project) }

    before { installation.update!(self_monitoring_project: project, self_monitoring_api_key: api_key) }

    {
      "its key was revoked" => ->(key) { key.revoke! },
      "its project was archived" => ->(key) { key.project.update!(archived_at: Time.current) },
      "its project is no longer a Ruby one" => ->(key) { key.project.update_columns(integration_kind: "python") }
    }.each do |reason, break_destination|
      context "because #{reason}" do
        before do
          break_destination.call(api_key)
          installation.reload
        end

        it "can still be claimed" do
          installation.claim!(admin)

          expect(installation.reload).to be_claimed
          expect(installation).to have_attributes(
            claimed_by_user: admin,
            self_monitoring_project: project,
            self_monitoring_api_key: api_key
          )
        end

        it "can still be completed" do
          InstanceConfiguration::Registry.required_section_keys.each do |key|
            installation.step_for(key).mark_verified!(fingerprint: InstanceConfiguration.fingerprint(key), user: admin)
          end

          installation.complete!

          expect(installation.reload).to be_complete
          expect(installation).not_to be_onboarding_required
        end
      end
    end

    it "is checked again in full when only one half of it changes" do
      project.update!(archived_at: Time.current)
      installation.reload.self_monitoring_api_key = nil

      expect(installation).not_to be_valid
      expect(installation.errors[:self_monitoring_project]).to include("must be active")

      other_project = create(:project, :ruby)
      installation.reload.self_monitoring_project = other_project

      expect(installation).not_to be_valid
      expect(installation.errors[:self_monitoring_api_key]).to include("must belong to the self-monitoring project")
    end
  end
end
