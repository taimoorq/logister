# frozen_string_literal: true

require "rails_helper"

RSpec.describe User, type: :model do
  describe "associations" do
    it "has many projects" do
      association = described_class.reflect_on_association(:projects)
      expect(association.macro).to eq(:has_many)
      expect(association.options[:dependent]).to eq(:destroy)
    end

    it "has many shared_projects through project_memberships" do
      expect(users(:one).accessible_projects).to be_a(ActiveRecord::Relation)
    end
  end

  describe "validations" do
    it "validates name length at most 100" do
      user = User.new(email: "a@b.co", password: "password1234", name: "a" * 101)
      expect(user).not_to be_valid
      expect(user.errors[:name]).to be_present
    end

    it "allows blank name" do
      user = User.new(email: "a@b.co", password: "password1234", name: "")
      user.valid?
      expect(user.errors[:name]).to be_blank
    end

    it "validates presence and uniqueness of uuid" do
      user = users(:one)
      expect(user.uuid).to be_present
      dup = User.new(email: "other@example.com", password: "password1234", uuid: user.uuid)
      expect(dup).not_to be_valid
      expect(dup.errors[:uuid]).to include("has already been taken")
    end
  end

  describe "callbacks" do
    it "assigns uuid before validation when missing" do
      user = User.new(email: "new@example.com", password: "password1234")
      user.valid?
      expect(user.uuid).to be_present
      expect(user.uuid).to match(/\A[0-9a-f-]{36}\z/)
    end

    it "strips and blanks name" do
      user = User.new(email: "n@ex.com", password: "p", name: "  ")
      user.valid?
      expect(user.name).to be_blank
    end
  end

  describe "factory" do
    it "builds a valid user" do
      user = build(:user, name: "Jane")
      expect(user).to be_valid
      expect(user.name).to eq("Jane")
    end

    it "creates a confirmed user" do
      user = create(:user)
      expect(user).to be_persisted
      expect(user).to be_confirmed
      expect(user.email).to match(/@example\.com\z/)
    end
  end

  describe "#destroy!" do
    let(:owner) { create(:user) }
    let(:project) { create(:project, :android, user: owner) }
    let(:leaver) { create(:user) }

    before { create(:project_membership, :admin, project: project, user: leaver) }

    it "hands keys created in another owner's project to that owner, with their telemetry" do
      key = create(:api_key, project: project, user: leaver)
      event = create(:ingest_event, project: project, api_key: key)
      span = create(:trace_span, project: project, api_key: key)
      mobile_token = create(:mobile_ingest_token, project: project, api_key: key)

      leaver.destroy!

      expect(described_class.exists?(leaver.id)).to be(false)
      expect(ApiKey.authenticate(key.plain_token)).to eq(key)
      expect(key.reload.user).to eq(owner)
      expect(IngestEvent.where(id: event.id, api_key_id: key.id)).to exist
      expect(TraceSpan.where(id: span.id, api_key_id: key.id)).to exist
      expect(MobileIngestToken.where(id: mobile_token.id, api_key_id: key.id)).to exist
    end

    it "keeps a handed-over key when the user's keys were already loaded" do
      key = create(:api_key, project: project, user: leaver)
      expect(leaver.api_keys.to_a).to eq([ key ])

      leaver.destroy!

      expect(key.reload.user).to eq(owner)
    end

    it "keeps revoked keys and keys in archived projects as they were" do
      revoked = create(:api_key, :revoked, project: project, user: leaver)
      archived_project = create(:project, user: owner)
      archived = create(:api_key, project: archived_project, user: leaver)
      archived_project.update!(archived_at: Time.current)

      leaver.destroy!

      expect(revoked.reload).to have_attributes(user: owner, active?: false)
      expect(archived.reload.user).to eq(owner)
    end

    it "does not touch keys other people created" do
      owner_key = create(:api_key, project: project, user: owner)
      colleague_key = create(:api_key, project: project, user: create(:user))
      unrelated_key = create(:api_key)

      expect { leaver.destroy! }.not_to change {
        [ owner_key, colleague_key, unrelated_key ].map { |key| key.reload.attributes }
      }
    end

    it "gives each key to its own project's owner in one update" do
      other_project = create(:project)
      keys = [ project, project, other_project ].map { |shared| create(:api_key, project: shared, user: leaver) }

      queries = capture_sql { leaver.destroy! }

      expect(keys.map { |key| key.reload.user }).to eq([ owner, owner, other_project.user ])
      expect(queries.grep(/\AUPDATE "api_keys"/).size).to eq(1)
      expect(queries.grep(/\ADELETE FROM "api_keys"/)).to be_empty
    end

    it "leaves the keys with the user when the deletion is rolled back" do
      key = create(:api_key, project: project, user: leaver)
      create(:error_group_external_link, project: project, created_by: leaver)

      expect { leaver.destroy! }.to raise_error(ActiveRecord::InvalidForeignKey)

      expect(key.reload.user).to eq(leaver)
    end
  end

  describe "#to_param" do
    it "returns uuid" do
      user = users(:one)
      expect(user.to_param).to eq(user.uuid)
    end
  end

  describe "#accessible_projects" do
    it "returns projects owned by or shared with the user" do
      user = users(:one)
      expect(user.accessible_projects).to include(projects(:one))
    end

    it "includes shared projects for a member" do
      member = users(:two)
      expect(member.accessible_projects).to include(projects(:one))
    end

    it "keeps archived projects accessible while splitting active and archived lists" do
      user = users(:one)
      archived_project = create(:project, :archived, user: user)

      expect(user.accessible_projects).to include(archived_project)
      expect(user.active_projects).not_to include(archived_project)
      expect(user.archived_projects).to include(archived_project)
    end
  end

  describe "#manageable_projects" do
    it "returns owned projects" do
      expect(users(:one).manageable_projects).to include(projects(:one))
    end

    it "returns projects where the user is an admin" do
      project_memberships(:one).update!(role: :admin)

      expect(users(:two).manageable_projects).to include(projects(:one))
    end

    it "does not return projects where the user is a viewer" do
      expect(users(:two).manageable_projects).not_to include(projects(:one))
    end
  end
end
