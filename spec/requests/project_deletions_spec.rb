# frozen_string_literal: true

require "rails_helper"
require "nokogiri"

RSpec.describe "Deleting a project", type: :request do
  include ActiveJob::TestHelper

  let(:owner) { create(:user) }
  let(:project) { create(:project, user: owner, name: "Harbor API", slug: "harbor-api") }

  before { clear_enqueued_jobs }

  def document
    Nokogiri::HTML.parse(response.body)
  end

  it "shows what stops, what is deleted with its numbers and what stays" do
    key = create(:api_key, project: project, user: owner)
    create(:project_membership, project: project, user: create(:user))
    create_list(:error_group, 2, project: project)
    create_list(:ingest_event, 3, :log, project: project, api_key: key)
    sign_in owner

    get settings_general_delete_project_path(project)

    facts = document.at_css(".st-facts").text.squish
    expect(facts).to include("Its API key stops working the moment you confirm", "The other person here loses access to it.",
                             "2 issues", "3 events and traces", "Everyone’s account and your other projects.")
    expect(document.at_css("label[for='confirmation']").text).to eq("Type harbor-api to confirm")
    expect(document.at_css("form[action='#{archive_project_path(project)}'][data-confirm-dialog]").text).to include("Archive instead")
    expect(document.at_css("button.st-btn-danger[type='submit']").text).to eq("Delete Harbor API forever")
  end

  it "tombstones the project and queues the purge when the slug is typed" do
    key = create(:api_key, project: project, user: owner)
    sign_in owner

    expect { delete project_path(project), params: { confirmation: " harbor-api " } }
      .to change(ProjectPurge, :count).by(1).and change(Project, :count).by(0)

    purge = ProjectPurge.find_by!(project_uuid: project.uuid)
    expect(response).to redirect_to(project_purge_path(purge))
    expect(project.reload).to be_archived
    expect(project).to be_purge_pending
    expect(key.reload.revoked_at).to be_present
    expect(purge.steps.order(:position).pluck(:store_name)).to eq(ProjectPurge::STORE_ORDER)
    expect(ProjectPurgeJob).to have_been_enqueued.with(purge.id)
  end

  [ nil, "", "Harbor API", "harbor" ].each do |typed|
    it "deletes nothing when #{typed.inspect} is typed" do
      sign_in owner

      expect { delete project_path(project), params: { confirmation: typed }.compact }.not_to change(ProjectPurge, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(document.at_css("[role='alert']").text).to include("The name didn’t match, so nothing was deleted", "Type harbor-api exactly")
      expect(project.reload).not_to be_archived
    end
  end

  it "says nothing changed when the deletion could not be recorded" do
    sign_in owner
    purge = ProjectPurge.new.tap { |record| record.errors.add(:base, "Storage is busy") }
    allow_any_instance_of(Logister::ProjectPurgeRequest).to receive(:call).and_raise(ActiveRecord::RecordInvalid.new(purge))

    delete project_path(project), params: { confirmation: "harbor-api" }

    expect(response).to have_http_status(:unprocessable_content)
    expect(document.at_css("[role='alert']").text).to include("Harbor API was not deleted", "Storage is busy. Nothing changed.")
  end

  it "shows the deletion that is already running instead of starting another" do
    purge = Logister::ProjectPurgeRequest.new(project: project, requested_by: owner, enqueue: false).call
    sign_in owner

    get settings_general_delete_project_path(project)
    expect(response).to redirect_to(project_purge_path(purge))
    expect { delete project_path(project), params: { confirmation: "harbor-api" } }.not_to change(ProjectPurge, :count)
  end

  it "is for the owner only" do
    admin = create(:user)
    create(:project_membership, project: project, user: admin, role: :admin)

    [ admin, create(:user) ].each do |user|
      sign_in user
      get settings_general_delete_project_path(project)
      expect(response).to have_http_status(:not_found)
      sign_in user
      expect { delete project_path(project), params: { confirmation: "harbor-api" } }.not_to change(ProjectPurge, :count)
      expect(response).to have_http_status(:not_found)
    end
  end
end
