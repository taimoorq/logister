# frozen_string_literal: true

require "rails_helper"

RSpec.describe "GitHub installations", type: :request do
  describe "POST /projects/:project_uuid/github/installations/:uuid/sync" do
    it "resyncs repositories for an installation owned by the current user" do
      project = create(:project, user: users(:one), slug: "newsfeedreader", name: "News Feed Reader")
      installation = create(:github_installation, installed_by: users(:one))
      create(:project_github_installation, project: project, github_installation: installation, linked_by: users(:one))
      create(:github_repository, github_installation: installation, full_name: "taimoorq/logister")
      create(:github_repository, github_installation: installation, full_name: "taimoorq/newsfeedreader")
      result = Github::InstallationSync::Result.new(
        status: :synced,
        installation: installation,
        repositories: installation.github_repositories.to_a
      )
      allow(Github::InstallationSync).to receive(:resync).and_return(result)
      sign_in users(:one)

      post project_github_installation_sync_path(project, installation)

      expect(Github::InstallationSync).to have_received(:resync).with(installation: installation)
      expect(response).to redirect_to(settings_source_project_path(project))
      expect(flash[:settings_banner]).to eq("title" => "acme is synced", "detail" => "2 repositories are visible to Logister.")
      expect(project.source_repositories).to be_empty
    end

    it "allows a project admin to sync a linked installation they did not install" do
      project = create(:project, user: users(:one))
      installation = create(:github_installation, installed_by: users(:two))
      create(:project_membership, project: project, user: users(:two), role: :admin)
      create(:project_github_installation, project: project, github_installation: installation, linked_by: users(:one))
      result = Github::InstallationSync::Result.new(status: :synced, installation: installation, repositories: [])
      allow(Github::InstallationSync).to receive(:resync).and_return(result)
      sign_in users(:two)

      post project_github_installation_sync_path(project, installation)

      expect(response).to redirect_to(settings_source_project_path(project))
      expect(Github::InstallationSync).to have_received(:resync).with(installation: installation)
    end

    it "does not allow syncing an installation unlinked from the project" do
      project = create(:project, user: users(:one))
      installation = create(:github_installation, installed_by: users(:one))
      allow(Github::InstallationSync).to receive(:resync)
      sign_in users(:one)

      post project_github_installation_sync_path(project, installation)

      expect(response).to have_http_status(:not_found)
      expect(Github::InstallationSync).not_to have_received(:resync)
    end

    it "redirects with an alert when GitHub sync fails" do
      project = create(:project, user: users(:one))
      installation = create(:github_installation, installed_by: users(:one))
      create(:project_github_installation, project: project, github_installation: installation, linked_by: users(:one))
      allow(Github::InstallationSync).to receive(:resync).and_raise(Github::InstallationSync::Error, "unavailable")
      sign_in users(:one)

      post project_github_installation_sync_path(project, installation)

      expect(response).to redirect_to(settings_source_project_path(project))
      expect(flash[:alert]).to eq("GitHub didn’t answer, so acme was not synced. Nothing here changed. Try again in a minute.")
    end
  end

  describe "POST /projects/:project_uuid/github_installation_links" do
    it "links an existing installation installed by the current user" do
      project = create(:project, user: users(:one))
      installation = create(:github_installation, installed_by: users(:one))
      sign_in users(:one)

      expect {
        post project_github_installation_links_path(project), params: {
          github_installation: { uuid: installation.uuid }
        }
      }.to change(ProjectGithubInstallation, :count).by(1)

      expect(response).to redirect_to(settings_source_project_path(project, anchor: "source-repositories"))
      expect(project.github_installations.reload).to include(installation)
    end

    it "offers its repositories after an existing installation is linked" do
      allow(Logister::GithubAppConfig).to receive(:configured?).and_return(true)
      project = create(:project, user: users(:one))
      installation = create(:github_installation, installed_by: users(:one), account_login: "acme")
      create(:github_repository, github_installation: installation, full_name: "acme/private-api")
      sign_in users(:one)

      post project_github_installation_links_path(project), params: {
        github_installation: { uuid: installation.uuid }
      }
      follow_redirect!

      expect(response.body).to include("acme is connected, but no repository is")
      get settings_source_connect_repositories_project_path(project, account: installation.uuid)
      expect(response.body).to include("acme/private-api")
    end

    it "allows one installation to be linked to multiple projects" do
      first_project = create(:project, user: users(:one))
      second_project = create(:project, user: users(:one))
      installation = create(:github_installation, installed_by: users(:one))
      sign_in users(:one)

      post project_github_installation_links_path(first_project), params: {
        github_installation: { uuid: installation.uuid }
      }
      post project_github_installation_links_path(second_project), params: {
        github_installation: { uuid: installation.uuid }
      }

      expect(installation.projects.reload).to contain_exactly(first_project, second_project)
    end

    it "allows project admins to link their own existing installation" do
      project = create(:project, user: users(:one))
      create(:project_membership, project: project, user: users(:two), role: :admin)
      installation = create(:github_installation, installed_by: users(:two))
      sign_in users(:two)

      post project_github_installation_links_path(project), params: {
        github_installation: { uuid: installation.uuid }
      }

      expect(response).to redirect_to(settings_source_project_path(project, anchor: "source-repositories"))
      expect(project.github_installations.reload).to include(installation)
    end

    it "does not allow viewers to link installations" do
      project = create(:project, user: users(:one))
      create(:project_membership, project: project, user: users(:two), role: :viewer)
      installation = create(:github_installation, installed_by: users(:two))
      sign_in users(:two)

      post project_github_installation_links_path(project), params: {
        github_installation: { uuid: installation.uuid }
      }

      expect(response).to have_http_status(:not_found)
      expect(project.github_installations.reload).to be_empty
    end
  end

  describe "DELETE /projects/:project_uuid/github_installation_links/:uuid" do
    let(:project) { create(:project, user: users(:one), name: "Harbor API") }
    let(:installation) { create(:github_installation, installed_by: users(:one), account_login: "acme") }
    let!(:link) { create(:project_github_installation, project: project, github_installation: installation, linked_by: users(:one)) }

    def connect_repository
      github_repository = create(:github_repository, github_installation: installation, full_name: "acme/api")
      create(:project_source_repository, project: project, github_installation: installation, github_repository: github_repository, full_name: "acme/api")
    end

    it "disconnects the account and its repositories from this project only" do
      connect_repository
      other = create(:project_source_repository, project: project, github_installation: nil, full_name: "acme/by-name")
      elsewhere = create(:project_github_installation, project: create(:project, user: users(:one)), github_installation: installation)
      sign_in users(:one)

      delete project_github_installation_link_path(project, link), params: { with_repositories: "1" }

      expect(response).to redirect_to(settings_source_project_path(project))
      expect(flash[:settings_banner]).to include("title" => "acme is disconnected from Harbor API")
      expect(project.source_repositories.reload).to contain_exactly(other)
      expect(project.project_github_installations.reload).to be_empty
      expect(elsewhere.reload).to be_persisted
      expect(installation.reload).to be_available
    end

    it "changes nothing while repositories are connected and the request does not include them" do
      connect_repository
      sign_in users(:one)

      expect { delete project_github_installation_link_path(project, link) }
        .not_to change { [ ProjectGithubInstallation.count, ProjectSourceRepository.count ] }

      expect(response).to redirect_to(settings_source_project_path(project))
      expect(flash[:alert]).to include("acme is still connected", "Remove its repositories")
    end

    it "is not found for a member" do
      create(:project_membership, project: project, user: users(:two))
      sign_in users(:two)

      delete project_github_installation_link_path(project, link), params: { with_repositories: "1" }

      expect(response).to have_http_status(:not_found)
      expect(link.reload).to be_persisted
    end
  end
end
