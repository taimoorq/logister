# frozen_string_literal: true

require "rails_helper"
require "cgi"

RSpec.describe "Project source repositories", type: :request do
  def stub_github_app_configured
    allow(Logister::GithubAppConfig).to receive(:configured?).and_return(true)
    allow(Logister::GithubAppConfig).to receive(:app_id).and_return("123")
    allow(Logister::GithubAppConfig).to receive(:private_key_pem).and_return("private-key")
    allow(Logister::GithubAppConfig).to receive(:webhook_secret).and_return("secret")
    allow(Logister::GithubAppConfig).to receive(:install_url).and_return("https://github.com/apps/logister/installations/new")
  end

  def stub_github_app_unconfigured
    allow(Logister::GithubAppConfig).to receive(:configured?).and_return(false)
    allow(Logister::GithubAppConfig).to receive(:app_id).and_return(nil)
    allow(Logister::GithubAppConfig).to receive(:private_key_pem).and_return(nil)
    allow(Logister::GithubAppConfig).to receive(:webhook_secret).and_return(nil)
    allow(Logister::GithubAppConfig).to receive(:install_url).and_return(nil)
  end

  def document
    Nokogiri::HTML.parse(response.body)
  end

  def group(title)
    document.css(".st-group").find { |node| node.at_css(".st-group-title")&.text == title }
  end

  describe "POST /projects/:uuid/source_repositories" do
    it "adds a source repository to an owned project" do
      project = create(:project, user: users(:one))
      sign_in users(:one)

      post project_source_repositories_path(project), params: {
        project_source_repository: {
          provider: "github",
          full_name: " https://github.com/acme/storefront.git ",
          default_branch: " main ",
          runtime_root: " /app ",
          source_root: " services/storefront ",
          enabled: "1"
        }
      }

      expect(response).to redirect_to(settings_source_project_path(project))
      repository = project.source_repositories.find_by!(full_name: "acme/storefront")
      expect(repository).to be_enabled
      expect(repository.default_branch).to eq("main")
      expect(repository.runtime_root).to eq("/app")
      expect(repository.source_root).to eq("services/storefront")
    end

    it "shows the step again with what is wrong" do
      project = create(:project, user: users(:one))
      sign_in users(:one)

      post project_source_repositories_path(project), params: {
        project_source_repository: {
          provider: "github",
          full_name: "not a repo",
          source_root: "../bad",
          enabled: "1"
        }
      }

      expect(response).to have_http_status(:unprocessable_content)
      expect(document.at_css("h1").text).to eq("Add a repository by name")
      alert = document.at_css(".st-banner[role='alert']").text.squish
      expect(alert).to include("The repository wasn’t added", "Source root cannot include path traversal", "Fix that, then try again.")
      expect(document.at_css("input[name='project_source_repository[full_name]']")["value"]).to eq("not a repo")
    end

    it "adds a source repository from a synced GitHub repository" do
      project = create(:project, user: users(:one))
      installation = create(:github_installation, installed_by: users(:one))
      github_repository = create(
        :github_repository,
        github_installation: installation,
        full_name: "acme/private-api",
        default_branch: "trunk",
        external_id: 555
      )
      create(:project_github_installation, project: project, github_installation: installation, linked_by: users(:one))
      sign_in users(:one)

      post project_source_repositories_path(project), params: {
        project_source_repository: {
          provider: "github",
          github_repository_id: github_repository.id,
          runtime_root: "/srv/app",
          enabled: "1"
        }
      }

      expect(response).to redirect_to(settings_source_project_path(project))
      repository = project.source_repositories.find_by!(full_name: "acme/private-api")
      expect(repository.github_repository).to eq(github_repository)
      expect(repository.github_installation).to eq(installation)
      expect(repository.default_branch).to eq("trunk")
      expect(repository.external_id).to eq(555)
    end

    it "upgrades an existing manual mapping when connecting the same synced repository" do
      project = create(:project, user: users(:one))
      installation = create(:github_installation, installed_by: users(:one))
      github_repository = create(
        :github_repository,
        github_installation: installation,
        full_name: "acme/private-api",
        default_branch: "trunk",
        external_id: 555
      )
      create(:project_github_installation, project: project, github_installation: installation, linked_by: users(:one))
      manual_mapping = create(
        :project_source_repository,
        project: project,
        github_installation: nil,
        github_repository: nil,
        full_name: "acme/private-api",
        default_branch: "main"
      )
      sign_in users(:one)

      expect {
        post project_source_repositories_path(project), params: {
          project_source_repository: {
            provider: "github",
            github_repository_id: github_repository.id,
            enabled: "1"
          }
        }
      }.not_to change(ProjectSourceRepository, :count)

      expect(response).to redirect_to(settings_source_project_path(project))
      manual_mapping.reload
      expect(manual_mapping.github_repository).to eq(github_repository)
      expect(manual_mapping.github_installation).to eq(installation)
      expect(manual_mapping.default_branch).to eq("main")
    end

    it "does not attach synced repositories from unlinked installations" do
      project = create(:project, user: users(:one))
      github_repository = create(
        :github_repository,
        github_installation: create(:github_installation, installed_by: users(:one))
      )
      sign_in users(:one)

      post project_source_repositories_path(project), params: {
        project_source_repository: {
          provider: "github",
          github_repository_id: github_repository.id,
          enabled: "1"
        }
      }

      expect(response).to have_http_status(:unprocessable_content)
      expect(project.source_repositories).to be_empty
    end

    it "allows project admins to connect linked repositories" do
      project = create(:project, user: users(:one))
      installation = create(:github_installation, installed_by: users(:one))
      github_repository = create(:github_repository, github_installation: installation, full_name: "acme/private-api")
      create(:project_github_installation, project: project, github_installation: installation, linked_by: users(:one))
      create(:project_membership, project: project, user: users(:two), role: :admin)
      sign_in users(:two)

      post project_source_repositories_path(project), params: {
        project_source_repository: {
          provider: "github",
          github_repository_id: github_repository.id,
          enabled: "1"
        }
      }

      expect(response).to redirect_to(settings_source_project_path(project))
      expect(project.source_repositories.find_by!(full_name: "acme/private-api").github_repository).to eq(github_repository)
    end

    it "does not allow viewers to update source repositories" do
      project = create(:project, user: users(:one))
      create(:project_membership, project: project, user: users(:two))
      sign_in users(:two)

      post project_source_repositories_path(project), params: {
        project_source_repository: {
          provider: "github",
          full_name: "acme/storefront"
        }
      }

      expect(response).to have_http_status(:not_found)
      expect(project.source_repositories).to be_empty
    end
  end

  describe "PATCH /projects/:uuid/source_repositories/:uuid" do
    it "updates source repository mappings" do
      project = create(:project, user: users(:one))
      repository = create(:project_source_repository, project: project, full_name: "acme/storefront")
      sign_in users(:one)

      patch project_source_repository_path(project, repository), params: {
        project_source_repository: {
          provider: "github",
          full_name: "acme/storefront",
          default_branch: "production",
          runtime_root: "/srv/app",
          source_root: "apps/web",
          enabled: "0"
        }
      }

      expect(response).to redirect_to(settings_source_repository_project_path(project, repository))
      repository.reload
      expect(repository.default_branch).to eq("production")
      expect(repository.runtime_root).to eq("/srv/app")
      expect(repository.source_root).to eq("apps/web")
      expect(repository).not_to be_enabled
    end

    it "keeps what was typed when the paths are refused, and says what is wrong" do
      project = create(:project, user: users(:one))
      repository = create(:project_source_repository, project: project, full_name: "acme/storefront", source_root: "apps/web")
      sign_in users(:one)

      patch project_source_repository_path(project, repository), params: {
        project_source_repository: { default_branch: "main", runtime_root: "/app", source_root: "../secrets" }
      }

      expect(response).to have_http_status(:unprocessable_content)
      expect(document.at_css("h1").text).to eq("acme/storefront")
      expect(document.at_css(".st-banner[role='alert']").text.squish).to include("Your changes weren’t saved", "Source root cannot include path traversal")
      expect(document.at_css("input[name='project_source_repository[source_root]']")["value"]).to eq("../secrets")
      expect(repository.reload.source_root).to eq("apps/web")
    end

    it "saves the switch at once and says so in its row" do
      project = create(:project, user: users(:one))
      repository = create(:project_source_repository, project: project, full_name: "acme/storefront")
      sign_in users(:one)

      patch project_source_repository_path(project, repository), params: { project_source_repository: { enabled: "0" } }, as: :turbo_stream

      expect(response.media_type).to eq("text/vnd.turbo-stream.html")
      expect(response.body).to include("enabled_project_source_repository_#{repository.id}_status", "Stack frames no longer open in it")
      expect(repository.reload).not_to be_enabled

      patch project_source_repository_path(project, repository), params: { project_source_repository: { enabled: "1" } }
      expect(response).to redirect_to(settings_source_repository_project_path(project, repository))
      expect(repository.reload).to be_enabled
    end

    it "does not let viewers change a repository" do
      project = create(:project, user: users(:one))
      repository = create(:project_source_repository, project: project)
      create(:project_membership, project: project, user: users(:two))
      sign_in users(:two)

      patch project_source_repository_path(project, repository), params: { project_source_repository: { enabled: "0" } }

      expect(response).to have_http_status(:not_found)
      expect(repository.reload).to be_enabled
    end
  end

  describe "DELETE /projects/:uuid/source_repositories/:uuid" do
    it "removes the repository, keeps its deployments and says what happens" do
      project = create(:project, user: users(:one))
      repository = create(:project_source_repository, project: project, full_name: "acme/storefront")
      deployment = create(:project_deployment, project: project, project_source_repository: repository)
      sign_in users(:one)

      delete project_source_repository_path(project, repository)

      expect(response).to redirect_to(settings_source_project_path(project))
      follow_redirect!
      expect(document.at_css(".st-banner").text.squish).to include("acme/storefront is no longer connected", "you can add it back")
      expect(project.source_repositories).to be_empty
      expect(deployment.reload.project_source_repository).to be_nil
    end

    it "does not let viewers remove a repository" do
      project = create(:project, user: users(:one))
      repository = create(:project_source_repository, project: project)
      create(:project_membership, project: project, user: users(:two))
      sign_in users(:two)

      delete project_source_repository_path(project, repository)

      expect(response).to have_http_status(:not_found)
      expect(project.source_repositories.count).to eq(1)
    end
  end

  describe "the Source code page" do
    let(:project) { create(:project, user: users(:one), name: "Harbor API") }
    let(:installation) { create(:github_installation, installed_by: users(:one), account_login: "acme") }

    def connect_repository(name = "acme/harbor-api", **attributes)
      create(:project_github_installation, project: project, github_installation: installation, linked_by: users(:one)) unless project.project_github_installations.exists?
      github_repository = create(:github_repository, github_installation: installation, full_name: name, last_synced_at: 3.minutes.ago)
      create(:project_source_repository, project: project, github_installation: installation, github_repository: github_repository, full_name: name, runtime_root: nil, **attributes)
    end

    context "when GitHub is set up on this Logister" do
      before do
        stub_github_app_configured
        sign_in users(:one)
      end

      it "offers one next step while nothing is connected" do
        get settings_source_project_path(project)

        expect(document.at_css("h1").text).to eq("Source code")
        expect(document.at_css(".st-pill").text).to eq("Not connected")
        step = document.at_css(".st-next")
        expect(step.at_css("a")["href"]).to eq(settings_source_connect_project_path(project))
        expect(group("Repositories").at_css("a[href='#{settings_source_add_project_path(project)}']")).to be_present
        expect(group("Disconnect")).to be_nil
      end

      it "says what stack frames open in, and shows each repository and account with its values" do
        repository = connect_repository
        connect_repository("acme/mono", source_root: "packages/api", runtime_root: "/srv", enabled: false)

        get settings_source_project_path(project)

        expect(document.at_css(".st-pill").text).to eq("Connected")
        expect(document.text.squish).to include("Stack frames open in acme/harbor-api on GitHub. Repositories were last synced 3 minutes ago.")
        rows = group("Repositories")
        expect(rows.text.squish).to include("Branch main · code at the repository root", "Branch main · code in packages/api · runs from /srv")
        expect(rows.at_css("a[href='#{settings_source_repository_project_path(project, repository)}']")).to be_present
        account = group("GitHub account")
        expect(account.text.squish).to include("acme", "Connected by #{users(:one).email}", "2 repositories visible", "Code and metadata, read-only")
        expect(account.at_css("form[action='#{project_github_installation_sync_path(project, installation)}'] button")["disabled"]).to be_nil
        expect(document.at_css("a[href='#{settings_source_connect_repositories_project_path(project, account: installation.uuid)}']").text).to include("Add a repository")
      end

      it "asks for a repository when only the account is connected" do
        create(:project_github_installation, project: project, github_installation: installation, linked_by: users(:one))

        get settings_source_project_path(project)

        expect(document.at_css(".st-next").text.squish).to include("Pick the repositories Harbor API runs", "acme is connected, but no repository is")
      end

      it "names a repository GitHub does not show, and how to get it back" do
        create(:project_source_repository, project: project, github_installation: nil, full_name: "acme/hidden")

        get settings_source_project_path(project)

        expect(document.at_css(".st-pill").text).to eq("Needs a look")
        expect(document.at_css(".st-banner").text.squish).to include("Logister can’t read acme/hidden", "Choose it on GitHub, sync, then pick it here.")
        expect(group("Repositories").text).to include("Can’t be read")
      end

      it "says when every repository is turned off" do
        connect_repository(enabled: false)

        get settings_source_project_path(project)

        expect(document.at_css(".st-pill").text).to eq("Off")
        expect(document.text).to include("Every repository is turned off here")
      end

      it "names a suspended account and offers no sync for it" do
        connect_repository
        installation.update!(active: false)

        get settings_source_project_path(project)

        expect(document.at_css(".st-banner").text.squish).to include("GitHub no longer lets Logister read acme", "Restore it on GitHub, or connect another account.")
        expect(document.at_css("form[action='#{project_github_installation_sync_path(project, installation)}']")).to be_nil
        expect(group("GitHub account").text).to include("Suspended")
      end

      it "lists what leaves with an account in the disconnect dialog" do
        connect_repository
        link = project.project_github_installations.first

        get settings_source_project_path(project)

        form = document.at_css("form[action='#{project_github_installation_link_path(project, link)}']")
        expect(form.at_css("input[name='with_repositories']")["value"]).to eq("1")
        dialog = document.at_css("dialog##{form["data-confirm-dialog"]}").text.squish
        expect(dialog).to include("Disconnect acme from Harbor API?", "Stack frames in Harbor API stop opening in acme/harbor-api.", "That repository leaves this project", "Everything on GitHub")
      end

      it "shows a project admin the account someone else connected" do
        connect_repository
        create(:project_membership, project: project, user: users(:two), role: :admin)
        sign_in users(:two)

        get settings_source_project_path(project)

        expect(response).to have_http_status(:ok)
        expect(document.text).to include("acme/harbor-api", "Connected by #{users(:one).email}")
      end
    end

    context "when GitHub is not set up on this Logister" do
      before { stub_github_app_unconfigured }

      it "tells a project admin who can fix it, and gives them a link to send" do
        sign_in users(:one)

        get settings_source_project_path(project)

        expect(document.at_css(".st-pill").text).to eq("Not available yet")
        step = document.at_css(".st-next")
        expect(step.text.squish).to include("GitHub isn’t set up on this Logister yet", "A Logister admin adds the GitHub App once")
        expect(step.at_css("[data-controller='copy']")["data-copy-text-value"]).to end_with("/admin/installation/github")
        expect(step.at_css("a")).to be_nil
        needs = group("What the admin needs to do").text
        expect(needs).to include("LOGISTER_GITHUB_APP_ID", "LOGISTER_GITHUB_WEBHOOK_SECRET", github_setup_url, github_webhooks_url)
      end

      it "sends an instance admin straight to the GitHub App settings" do
        allow_any_instance_of(ProjectSettingsController).to receive(:admin_user?).and_return(true)
        sign_in users(:one)

        get settings_source_project_path(project)

        step = document.at_css(".st-next")
        expect(step.text.squish).to include("You can fix this", "Set up the GitHub App")
        expect(step.at_css("a")["href"]).to eq(admin_installation_section_path("github"))
      end

      it "still shows a repository that was added by name, as one it cannot read" do
        create(:project_source_repository, project: project, github_installation: nil, full_name: "acme/by-name")
        sign_in users(:one)

        get settings_source_project_path(project)

        expect(group("Repositories").text).to include("acme/by-name", "Can’t be read")
      end
    end

    it "is not there for a member" do
      create(:project_membership, project: project, user: users(:two))
      repository = create(:project_source_repository, project: project)

      [ settings_source_project_path(project), settings_source_access_project_path(project), settings_source_add_project_path(project),
        settings_source_repository_project_path(project, repository) ].each do |path|
        sign_in users(:two)
        get path
        expect(response).to have_http_status(:not_found), path
      end
    end
  end

  describe "What Logister can read" do
    it "says in words what GitHub allows, with writing told apart from reading" do
      project = create(:project, user: users(:one))
      installation = create(:github_installation, account_login: "acme", permissions: { "contents" => "read", "issues" => "write", "metadata" => "read" })
      create(:project_github_installation, project: project, github_installation: installation, linked_by: users(:one))
      sign_in users(:one)

      get settings_source_access_project_path(project)

      rows = group("acme").css(".st-row").map { |row| row.text.squish }
      expect(rows).to include(a_string_matching(/\ACode .*Read-only\z/), a_string_matching(/\AIssues .*Read and change\z/))

      stub_github_app_configured
      get settings_source_project_path(project)
      expect(group("GitHub account").text).to include("Code read-only · can open issues")
    end
  end

  describe "a repository's own page" do
    let(:project) { create(:project, user: users(:one), name: "Harbor API") }

    before do
      stub_github_app_configured
      sign_in users(:one)
    end

    it "holds its paths as a draft, its switch and its removal" do
      repository = create(:project_source_repository, project: project, full_name: "acme/storefront", runtime_root: "/app", source_root: "apps/web")
      create(:project_deployment, project: project, project_source_repository: repository)

      get settings_source_repository_project_path(project, repository)

      expect(document.at_css("h1").text).to eq("acme/storefront")
      draft = document.at_css("form[data-controller='draft']")
      expect(draft.css("input[type='text']").map { |field| field["value"] }).to eq([ "main", "/app", "apps/web" ])
      expect(draft.at_css("input[role='switch']")).to be_nil
      expect(document.at_css("input[role='switch']")["checked"]).to be_present
      dialog = document.at_css("dialog[id^='remove_']").text.squish
      expect(dialog).to include("Stack frames in Harbor API stop opening in acme/storefront", "Its branch, runtime prefix and source root", "the 1 deployment recorded here")
    end

    it "is not found through another project" do
      other = create(:project_source_repository, project: create(:project))

      get settings_source_repository_project_path(project, other)

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "adding a repository by name" do
    it "says it starts working once GitHub shows it" do
      stub_github_app_configured
      project = create(:project, user: users(:one))
      sign_in users(:one)

      get settings_source_add_project_path(project)
      expect(document.at_css("form[action='#{project_source_repositories_path(project)}'] input[name='project_source_repository[full_name]']")).to be_present

      post project_source_repositories_path(project), params: { project_source_repository: { full_name: "acme/later", enabled: "1" } }
      follow_redirect!

      expect(document.at_css(".st-banner").text.squish).to include("acme/later is added", "Stack frames open in it once GitHub lets Logister read it.")
    end
  end
end
