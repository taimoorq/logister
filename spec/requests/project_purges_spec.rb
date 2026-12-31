# frozen_string_literal: true

require "rails_helper"
require "nokogiri"

RSpec.describe "A project's deletion", type: :request do
  include ActiveJob::TestHelper

  let(:owner) { create(:user, name: "Dana Kim") }
  let(:project) { create(:project, user: owner, name: "Harbor API") }
  let(:purge) { Logister::ProjectPurgeRequest.new(project: project, requested_by: owner, enqueue: false).call }

  before { clear_enqueued_jobs }

  def document
    Nokogiri::HTML.parse(response.body)
  end

  def stages
    document.css("[data-stage]").to_h { |stage| [ stage["data-stage"], stage["data-state"] ] }
  end

  def finish(*stores)
    stores.each { |store| step(store).update!(status: "completed") }
  end

  def step(store)
    purge.steps.find_by!(store_name: store)
  end

  it "names each stage and says it carries on by itself" do
    finish("archives")
    step("clickhouse").update!(status: "awaiting_external", result: { "retry_at" => 1.minute.from_now.iso8601 })
    purge.update!(status: "awaiting_external", current_step: "clickhouse")
    sign_in owner

    get project_purge_path(purge)

    expect(document.at_css("h1").text).to eq("Harbor API is being deleted")
    expect(stages).to eq("tombstone" => "done", "archives" => "done", "clickhouse" => "current", "postgresql" => "upcoming", "redis" => "upcoming")
    expect(document.text.squish).to include("You started this", "You can leave this page. Deletion carries on")
    expect(document.at_css("[data-controller='frame-refresh']")["data-frame-refresh-url-value"]).to eq(project_purge_path(purge))
    expect(document.at_css("form[action='#{retry_project_purge_path(purge)}']")).to be_nil
  end

  it "offers to continue when a stage failed, and shows the server's reason to instance admins only" do
    finish("archives")
    step("clickhouse").update!(status: "failed", last_error_message: "connection refused")
    purge.update!(status: "failed", current_step: "clickhouse", last_error_message: "connection refused")
    sign_in owner

    get project_purge_path(purge)

    expect(document.at_css("[role='alert']").text.squish).to include(
      "Deletion paused while removing analytics data", "Nothing was restored, and the project still refuses data. Continuing picks up where it stopped."
    )
    expect(document.at_css("form[action='#{retry_project_purge_path(purge)}'] button").text).to eq("Continue deletion")
    expect(document.at_css("[data-controller='frame-refresh']")).to be_nil
    expect(document.text).not_to include("connection refused")

    original = ENV["LOGISTER_ADMIN_EMAILS"]
    ENV["LOGISTER_ADMIN_EMAILS"] = owner.email
    get project_purge_path(purge)
    expect(document.text).to include("What the server reported", "connection refused")
  ensure
    ENV["LOGISTER_ADMIN_EMAILS"] = original
  end

  it "stays open to the person who asked for it after the project's row is gone" do
    finish(*ProjectPurge::STORE_ORDER)
    purge.update!(status: "completed", completed_at: Time.current, project: nil)
    sign_in owner

    get project_purge_path(purge)

    expect(document.at_css("h1").text).to eq("Harbor API is deleted")
    expect(document.at_css("[data-controller='frame-refresh']")).to be_nil
  end

  it "answers a refresh with the changing part only, and stops checking after a while" do
    sign_in owner

    get project_purge_path(purge, attempt: 3), headers: { "Turbo-Frame" => "progress" }
    expect(response.body.strip).to start_with("<turbo-frame")
    expect(document.at_css("[data-controller='frame-refresh']")["data-frame-refresh-attempt-value"]).to eq("3")

    get project_purge_path(purge, attempt: ProjectPurgesController::MAX_REFRESHES)
    expect(document.at_css("[data-controller='frame-refresh']")).to be_nil
    expect(document.text).to include("Check again")
  end

  it "continues from the stage that stopped" do
    purge.update!(status: "awaiting_external", current_step: "clickhouse")
    step("clickhouse").update!(status: "awaiting_external")
    sign_in owner

    post retry_project_purge_path(purge)

    expect(response).to redirect_to(project_purge_path(purge))
    expect(flash[:notice]).to include("continues from the stage where it stopped")
    expect(ProjectPurgeJob).to have_been_enqueued.with(purge.id)
    expect(purge.reload.status).to eq("tombstoned")
  end

  it "is not revealed to anyone else, project admins included" do
    admin = create(:user)
    create(:project_membership, project: project, user: admin, role: :admin)

    [ admin, create(:user) ].each do |user|
      sign_in user
      get project_purge_path(purge)
      expect(response).to have_http_status(:not_found)
      post retry_project_purge_path(purge)
      expect(response).to have_http_status(:not_found)
    end
    get project_purge_path(id: 0)
    expect(response).to have_http_status(:not_found)
    expect(ProjectPurgeJob).not_to have_been_enqueued
  end

  it "asks a signed-out visitor to sign in" do
    get project_purge_path(purge)
    expect(response).to redirect_to(new_user_session_path)
  end
end
