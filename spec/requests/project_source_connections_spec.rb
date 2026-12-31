# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Connecting GitHub to a project", type: :request do
  let(:owner) { users(:one) }
  let(:project) { create(:project, user: owner, name: "Harbor API") }
  let(:installation) { create(:github_installation, installed_by: owner, account_login: "acme") }
  let(:install_url) { "https://github.com/apps/logister/installations/new?state=signed" }

  def document
    Nokogiri::HTML.parse(response.body)
  end

  def alert_text
    document.at_css(".st-banner[role='alert']").text.squish
  end

  def repository(name, **attributes)
    create(:github_repository, github_installation: installation, full_name: name, **attributes)
  end

  before do
    allow(Logister::GithubAppConfig).to receive(:configured?).and_return(true)
    allow(Logister::GithubAppConfig).to receive(:install_url).and_return(install_url)
    sign_in owner
  end

  describe "who may open it" do
    let(:addresses) do
      [
        [ :get, settings_source_connect_project_path(project) ],
        [ :get, settings_source_connect_repositories_project_path(project, account: installation.uuid) ],
        [ :post, settings_source_connect_repositories_project_path(project, account: installation.uuid) ],
        [ :post, settings_source_connect_sync_project_path(project, account: installation.uuid) ],
        [ :get, settings_source_connect_paths_project_path(project) ],
        [ :patch, settings_source_connect_paths_project_path(project) ]
      ]
    end

    it "is not found for a member" do
      create(:project_membership, project: project, user: users(:two))

      addresses.each do |verb, path|
        sign_in users(:two)
        public_send(verb, path)
        expect(response).to have_http_status(:not_found), "#{verb} #{path}"
      end
      expect(project.project_github_installations).to be_empty
    end

    it "asks a signed-out person to sign in" do
      sign_out owner

      addresses.each do |verb, path|
        public_send(verb, path)
        expect(response).to redirect_to(new_user_session_path), "#{verb} #{path}"
      end
    end

    it "goes back to the page that says who can help when this Logister has no GitHub App" do
      allow(Logister::GithubAppConfig).to receive(:configured?).and_return(false)

      addresses.each do |verb, path|
        public_send(verb, path)
        expect(response).to redirect_to(settings_source_project_path(project)), "#{verb} #{path}"
      end
    end
  end

  describe "choosing the account" do
    it "offers the project's accounts, the person's own, and GitHub for another one" do
      create(:project_github_installation, project: project, github_installation: installation, linked_by: owner)
      own = create(:github_installation, installed_by: owner, account_login: "side-project")
      create(:github_installation, installed_by: users(:two), account_login: "someone-else")

      get settings_source_connect_project_path(project)

      expect(document.at_css("h1").text).to eq("Which GitHub account has the code?")
      expect(document.at_css(".st-task-exit")["href"]).to eq(settings_source_project_path(project))
      expect(document.css("input[type='radio']").map { |radio| radio["value"] }).to eq([ installation.uuid, own.uuid ])
      expect(document.at_css("input[checked]")["value"]).to eq(installation.uuid)
      expect(document.text).not_to include("someone-else")
      expect(document.at_css("a[href='#{install_url}']").text).to eq("Open GitHub")
      expect(document.at_css("form.st-form")["method"]).to eq("get")
    end

    it "does not offer an account GitHub suspended" do
      installation.update!(active: false)

      get settings_source_connect_project_path(project)

      expect(document.at_css("input[type='radio']")["disabled"]).to be_present
      expect(document.text).to include("Suspended or removed on GitHub")
      expect(document.at_css("button[type='submit']")).to be_nil
    end

    it "sends someone without an account to GitHub first" do
      get settings_source_connect_project_path(project)

      expect(document.css("input[type='radio']")).to be_empty
      expect(document.at_css("a.st-btn-primary")["href"]).to eq(install_url)
    end

    it "says what is missing when the app has no install address" do
      allow(Logister::GithubAppConfig).to receive(:install_url).and_return(nil)

      get settings_source_connect_project_path(project)

      expect(document.at_css(".st-banner").text.squish).to include("This Logister doesn’t know where to install its GitHub App", "Nothing changed.", "Copy a link for your admin")
    end
  end

  describe "picking repositories" do
    it "lists what GitHub shows, with what is connected already ticked and locked" do
      api = repository("acme/api", metadata: { "language" => "Ruby", "pushed_at" => 2.hours.ago.iso8601 })
      connected = repository("acme/web")
      repository("acme/retired", archived: true)
      repository("acme/hidden", active: false)
      create(:project_source_repository, project: project, github_installation: installation, github_repository: connected, full_name: "acme/web")

      get settings_source_connect_repositories_project_path(project, account: installation.uuid)

      expect(document.at_css("h1").text).to eq("Pick the repositories Harbor API runs")
      boxes = document.css("input[name='repository_ids[]']")
      expect(boxes.map { |box| box["value"].to_i }).to eq([ api.id, connected.id ])
      expect(boxes.map { |box| box["disabled"].present? }).to eq([ false, true ])
      expect(document.text.squish).to include("Ruby · updated about 2 hours ago", "Already connected", "Showing all 2.")
      expect(document.text).not_to include("acme/retired", "acme/hidden")
      expect(project.project_github_installations).to be_empty
    end

    it "goes back to the first step for an account the person cannot use" do
      other = create(:github_installation, installed_by: users(:two))

      [ other.uuid, "x", nil ].each do |account|
        get settings_source_connect_repositories_project_path(project, account: account)
        expect(response).to redirect_to(settings_source_connect_project_path(project))
        post settings_source_connect_repositories_project_path(project), params: { account: account, repository_ids: [ 1 ] }
        expect(response).to redirect_to(settings_source_connect_project_path(project))
      end
      expect(project.project_github_installations).to be_empty
    end

    it "connects the account and every picked repository together, then offers the paths" do
      api, web = repository("acme/api"), repository("acme/web", default_branch: "trunk")
      repository("acme/docs")

      post settings_source_connect_repositories_project_path(project), params: { account: installation.uuid, repository_ids: [ api.id, web.id ] }

      connected = project.source_repositories.order(:full_name)
      expect(connected.map(&:full_name)).to eq(%w[acme/api acme/web])
      expect(connected.map(&:default_branch)).to eq(%w[main trunk])
      expect(project.github_installations).to eq([ installation ])
      expect(project.project_github_installations.first.linked_by).to eq(owner)
      expect(response).to redirect_to(settings_source_connect_paths_project_path(project, repositories: connected.map(&:uuid)))
      follow_redirect!
      expect(document.at_css("h1").text).to eq("Check where the code lives")
    end

    it "connects a repository that was added by name instead of adding it twice" do
      api = repository("acme/api")
      by_name = create(:project_source_repository, project: project, github_installation: nil, full_name: "acme/api", source_root: "packages/api")

      post settings_source_connect_repositories_project_path(project), params: { account: installation.uuid, repository_ids: [ api.id ] }

      expect(project.source_repositories).to eq([ by_name ])
      expect(by_name.reload).to have_attributes(github_repository: api, source_root: "packages/api")
    end

    it "asks for a repository when none is picked" do
      repository("acme/api")

      post settings_source_connect_repositories_project_path(project), params: { account: installation.uuid }

      expect(response).to have_http_status(:unprocessable_content)
      expect(alert_text).to include("No repository was connected", "Pick at least one repository.")
      expect(project.project_github_installations).to be_empty
    end

    it "connects nothing when one of them is no longer shown by GitHub" do
      api, gone = repository("acme/api"), repository("acme/gone", active: false)

      post settings_source_connect_repositories_project_path(project), params: { account: installation.uuid, repository_ids: [ api.id, gone.id ] }

      expect(response).to have_http_status(:unprocessable_content)
      expect(alert_text).to include("GitHub no longer shows one of them to Logister. Sync from GitHub, then pick again.")
      expect(document.at_css("#repository_#{api.id}")["checked"]).to be_present
      expect(project.source_repositories).to be_empty
      expect(project.project_github_installations).to be_empty
    end

    it "never connects a repository of another account" do
      foreign = create(:github_repository)

      post settings_source_connect_repositories_project_path(project), params: { account: installation.uuid, repository_ids: [ foreign.id ] }

      expect(response).to have_http_status(:unprocessable_content)
      expect(project.source_repositories).to be_empty
    end

    it "saves nothing at all when a repository is refused" do
      api = repository("acme/api")
      allow_any_instance_of(ProjectSourceRepositoryConnector).to receive(:build).and_wrap_original do |original|
        original.call.tap { |result| result.source_repository.source_root = "../outside" }
      end

      post settings_source_connect_repositories_project_path(project), params: { account: installation.uuid, repository_ids: [ api.id ] }

      expect(response).to have_http_status(:unprocessable_content)
      expect(alert_text).to include("No repository was connected", "Source root cannot include path traversal")
      expect(project.project_github_installations).to be_empty
    end

    it "keeps what is picked while it syncs from GitHub" do
      api = repository("acme/api")
      allow(Github::InstallationSync).to receive(:resync)

      post settings_source_connect_sync_project_path(project), params: { account: installation.uuid, repository_ids: [ api.id ] }

      expect(Github::InstallationSync).to have_received(:resync).with(installation: installation)
      expect(response).to redirect_to(settings_source_connect_repositories_project_path(project, account: installation.uuid, repository_ids: [ api.id ]))
      follow_redirect!
      expect(document.at_css("#repository_#{api.id}")["checked"]).to be_present
    end

    it "says nothing was connected when GitHub does not answer" do
      allow(Github::InstallationSync).to receive(:resync).and_raise(Github::InstallationToken::Error, "down")

      post settings_source_connect_sync_project_path(project), params: { account: installation.uuid }

      expect(flash[:alert]).to eq("GitHub didn’t answer, so the list was not refreshed. Nothing was connected. Try again in a minute.")
    end
  end

  describe "checking paths" do
    let!(:api) { create(:project_source_repository, project: project, github_installation: installation, full_name: "acme/api", runtime_root: nil) }

    it "saves the paths and says what is connected" do
      patch settings_source_connect_paths_project_path(project), params: {
        repositories: { api.uuid => { default_branch: "main", runtime_root: "/app", source_root: "packages/api" } }
      }

      expect(api.reload).to have_attributes(runtime_root: "/app", source_root: "packages/api")
      expect(response).to redirect_to(settings_source_project_path(project))
      follow_redirect!
      expect(document.at_css(".st-banner").text.squish).to include("api is connected", "the exact line on main")
    end

    it "keeps the banner of the step before for someone who skips this one" do
      github_repository = repository("acme/web")
      post settings_source_connect_repositories_project_path(project), params: { account: installation.uuid, repository_ids: [ github_repository.id ] }
      follow_redirect!
      expect(document.at_css("a.st-btn[href='#{settings_source_project_path(project)}']").text).to eq("Skip this step")

      get settings_source_project_path(project)

      expect(document.at_css(".st-banner").text.squish).to include("web is connected")
    end

    it "saves none of them when one path is wrong, and says which" do
      web = create(:project_source_repository, project: project, github_installation: installation, full_name: "acme/web")

      patch settings_source_connect_paths_project_path(project), params: {
        repositories: { api.uuid => { runtime_root: "/srv" }, web.uuid => { source_root: "../outside" } }
      }

      expect(response).to have_http_status(:unprocessable_content)
      expect(alert_text).to include("The paths weren’t saved", "The repositories stay connected.", "web: Source root cannot include path traversal")
      expect(api.reload.runtime_root).to be_nil
      expect(document.at_css("input[value='../outside']")).to be_present
    end

    it "only touches this project's repositories" do
      other = create(:project_source_repository)

      get settings_source_connect_paths_project_path(project, repositories: [ other.uuid ])
      expect(response).to redirect_to(settings_source_project_path(project))
      patch settings_source_connect_paths_project_path(project), params: { repositories: { other.uuid => { source_root: "x" } } }
      expect(response).to redirect_to(settings_source_project_path(project))
      expect(other.reload.source_root).to be_nil
    end
  end
end
