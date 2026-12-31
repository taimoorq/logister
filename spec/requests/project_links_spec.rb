require "rails_helper"

RSpec.describe "Linked projects", type: :request do
  let(:owner) { users(:one) }
  let(:backend) { create(:project, user: owner, name: "StoreStuff.app") }
  let(:android) { create(:project, :android, user: owner, name: "StoreStuff Android") }
  let(:ios) { create(:project, :ios, user: owner, name: "StoreStuff iOS") }

  before { sign_in owner }

  def document
    Nokogiri::HTML.parse(response.body)
  end

  def group(title)
    document.css(".st-group").find { |node| node.at_css(".st-group-title")&.text == title }
  end

  def alert_text
    document.at_css(".st-banner[role='alert']").text.squish
  end

  def connection_params(peer, **attributes)
    { direction: "incoming", peer_project_uuid: peer.uuid, source_environment: "production", target_environment: "production" }.merge(attributes)
  end

  def link(source, target, from: "production", to: "production")
    ProjectLink.connect!(actor: owner, source: source, target: target, environment_pairs: [ { "source" => from, "target" => to } ])
  end

  describe "the page" do
    before { allow(ProjectCorrelationPolicy).to receive(:instance_enabled?).and_return(true) }

    it "lists links in both directions, each with its environments and an unlink dialog" do
      billing = create(:project, user: owner, name: "Billing")
      backend.update!(cross_project_correlations_enabled: true)
      incoming = link(ios, backend, from: "release")
      link(backend, billing)

      get settings_links_project_path(backend)

      expect(document.css("h1").map(&:text)).to eq([ "Linked projects" ])
      expect(document.text.squish).to include("1 project sends requests to StoreStuff.app, and it sends requests to 1 project.")
      sends = group("Send requests to StoreStuff.app")
      expect(sends.text.squish).to include("StoreStuff iOS", "iOS app · release to production")
      expect(sends.at_css("a[href='#{connections_project_path(backend, connected_project: ios.uuid, environment: "production")}']")).to be_present
      expect(group("StoreStuff.app sends requests to").text).to include("Billing")
      form = sends.at_css("form[action='#{project_project_link_path(backend, incoming)}']")
      dialog = document.at_css("dialog##{form["data-confirm-dialog"]}").text.squish
      expect(dialog).to include("Unlink StoreStuff iOS from StoreStuff.app?", "stop showing each other’s requests", "(release to production)", "who can open them")
    end

    it "offers both directions while nothing is linked, and only a backend for a mobile app" do
      get settings_links_project_path(backend)
      expect(document.css("a[href='#{settings_links_new_project_path(backend, direction: "incoming")}']").text).to eq("Link an app")
      expect(document.css("a[href='#{settings_links_new_project_path(backend, direction: "outgoing")}']").text).to eq("Link a backend")

      get settings_links_project_path(android)
      expect(group("Send requests to StoreStuff Android")).to be_nil
      expect(group("StoreStuff Android sends requests to").text).to include("Nothing linked yet")
    end

    it "says which linked projects still have it turned off, with a way there" do
      backend.update!(cross_project_correlations_enabled: true)
      link(ios, backend)

      get settings_links_project_path(backend)

      banner = document.at_css(".st-banner")
      expect(banner.text.squish).to include("Related requests are off in StoreStuff iOS", "Nothing is matched until they are on in both projects.")
      expect(banner.at_css("a")["href"]).to eq(settings_links_project_path(ios))
    end

    it "says when the whole instance has it turned off" do
      allow(ProjectCorrelationPolicy).to receive(:instance_enabled?).and_return(false)

      get settings_links_project_path(backend)

      expect(document.at_css(".st-banner").text.squish).to include("Related requests are off on this Logister", "Your links are saved", "Copy a link for your admin")
    end

    it "does not mention a link to a project the person cannot open" do
      link(ios, backend)
      ios.update!(user: users(:two))

      get settings_links_project_path(backend)

      expect(document.text).not_to include("StoreStuff iOS")
      expect(document.text).to include("StoreStuff.app isn’t linked to another project yet.")
    end

    it "sends an address from the old picker to the step it names" do
      get settings_links_project_path(backend, peer_project_uuid: android.uuid, direction: "incoming", setup_return: "extend/linked_projects")

      expect(response).to redirect_to(settings_links_new_environments_project_path(backend, direction: "incoming", peer_project_uuid: android.uuid, setup_return: "extend/linked_projects"))
    end
  end

  describe "the Find related requests switch" do
    it "saves at once and says so in its row" do
      patch correlation_setting_project_path(backend), params: { enabled: "1" }, as: :turbo_stream

      expect(response.body).to include("related_requests_status", "Related requests are on for StoreStuff.app")
      expect(backend.reload).to be_cross_project_correlations_enabled
    end

    it "goes back to the page without Turbo" do
      backend.update!(cross_project_correlations_enabled: true)

      patch correlation_setting_project_path(backend), params: { enabled: "0" }

      expect(response).to redirect_to(settings_links_project_path(backend))
      expect(backend.reload).not_to be_cross_project_correlations_enabled
    end
  end

  describe "choosing the project" do
    it "offers labeled choices and no self or inaccessible project" do
      android
      ios
      archived = create(:project, :archived, user: owner)
      purging = create(:project, user: owner, purge_requested_at: Time.current)

      get settings_links_new_project_path(backend)

      expect(document.at_css("h1").text).to eq("Which app sends requests to StoreStuff.app?")
      expect(document.at_css(".st-task-exit")["href"]).to eq(settings_links_project_path(backend))
      picker = document.at_css("select#peer_project_uuid")
      expect(picker.at_css("option[value='#{android.uuid}']").text).to include(android.name, "Android", android.slug)
      expect(picker.at_css("option[value='#{ios.uuid}']").text).to include(ios.name, "iOS", ios.slug)
      [ backend, archived, purging, projects(:two) ].each do |project|
        expect(picker.at_css("option[value='#{project.uuid}']")).to be_nil
      end
    end

    it "keeps a mobile app pointing to its backend" do
      ios
      backend

      get settings_links_new_project_path(android)

      expect(document.at_css("h1").text).to eq("Which backend does StoreStuff Android call?")
      expect(document.at_css("select option[value='#{ios.uuid}']")).to be_nil
      expect(document.at_css("a[href*='direction=incoming']")).to be_nil
    end

    it "says how to get a project to link when there is none" do
      alone = create(:project)
      sign_in alone.user

      get settings_links_new_project_path(alone)

      expect(document.at_css(".st-banner").text.squish).to include("There is no project to link yet", "ask the owner of an existing one to make you an admin there")
      expect(document.at_css("form.st-form")).to be_nil
    end

    it "disables a project that is already linked" do
      link(android, backend)

      get settings_links_new_project_path(backend)

      expect(document.at_css("option[value='#{android.uuid}']")["disabled"]).to be_present
    end
  end

  describe "matching environments" do
    it "offers each project's own recent environment names without silently choosing production" do
      create(:ingest_event, project: android, context: { environment: "release" })
      create(:trace_span, project: backend, context: { environment: "prod-eu" })
      create(:ingest_event, project: projects(:two), context: { environment: "secret-env" })

      get settings_links_new_environments_project_path(backend), params: { peer_project_uuid: android.uuid, direction: "incoming" }

      app_select = document.at_css("select#source_environment")
      backend_select = document.at_css("select#target_environment")
      expect(app_select.text).to include("release", "Another name…")
      expect(app_select.text).not_to include("prod-eu", "secret-env")
      expect(backend_select.text).to include("prod-eu")
      expect(backend_select.text).not_to include("release", "secret-env")
      expect(document.css("select option[selected]").map { |option| option["value"] }).to all(eq(""))
      expect(document.at_css("button[type='submit']").text).to eq("Link StoreStuff Android to StoreStuff.app")
      back = document.css("a").find { |anchor| anchor.text.include?("Choose project") && anchor["href"].include?("links/new?") }
      expect(back["href"]).to include("peer_project_uuid=#{android.uuid}")
    end

    it "goes back to the first step when no project is chosen" do
      get settings_links_new_environments_project_path(backend, direction: "outgoing")

      expect(response).to redirect_to(settings_links_new_project_path(backend, direction: "outgoing"))
    end
  end

  describe "linking" do
    it "links both mobile projects from the backend with the correct request direction and audits" do
      [ android, ios ].each do |mobile|
        expect {
          post project_project_links_path(backend), params: connection_params(mobile, source_environment: "release")
        }.to change(ProjectLink, :count).by(1).and change(ProjectLinkAudit, :count).by(1)
        expect(response).to have_http_status(:see_other)
        expect(ProjectLink.last).to have_attributes(source_project_id: mobile.id, target_project_id: backend.id,
          environment_pairs: [ { "source" => "release", "target" => "production" } ])
      end
    end

    it "links outwards too, and says what to turn on next" do
      allow(ProjectCorrelationPolicy).to receive(:instance_enabled?).and_return(true)
      backend.update!(cross_project_correlations_enabled: true)

      post project_project_links_path(android), params: connection_params(backend, direction: "outgoing")

      expect(ProjectLink.last).to have_attributes(source_project_id: android.id, target_project_id: backend.id)
      expect(response).to redirect_to(settings_links_project_path(android))
      expect(flash[:settings_banner]).to eq(
        "title" => "StoreStuff Android is linked to StoreStuff.app",
        "detail" => "Next, turn on Find related requests in StoreStuff Android. Issues show the matching request when it is on in both."
      )
    end

    it "says when the feature waits for an admin, and when nothing is left to do" do
      post project_project_links_path(backend), params: connection_params(android)
      expect(flash[:settings_banner]["detail"]).to include("once an admin of this Logister turns related requests on")

      allow(ProjectCorrelationPolicy).to receive(:instance_enabled?).and_return(true)
      [ backend, ios ].each { |project| project.update!(cross_project_correlations_enabled: true) }
      post project_project_links_path(backend), params: connection_params(ios)
      expect(flash[:settings_banner]["detail"]).to eq("New and existing issues in both projects show the matching request from the other.")
    end

    it "rejects reversed mobile-as-backend connections" do
      expect {
        post project_project_links_path(android), params: connection_params(backend)
      }.not_to change(ProjectLink, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(alert_text).to include("The projects weren’t linked", "Choose a backend project to receive requests from the mobile app.")
    end

    it "keeps project, direction and typed name after an invalid submission, then recovers" do
      attributes = connection_params(android, source_environment: "__custom__", custom_source_environment: "bad name")

      expect { post project_project_links_path(backend), params: attributes }.not_to change(ProjectLink, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(alert_text).to include("Choose an environment for StoreStuff Android, or type its exact name")
      expect(document.at_css("input[name='peer_project_uuid']")["value"]).to eq(android.uuid)
      expect(document.at_css("input[name='direction']")["value"]).to eq("incoming")
      expect(document.at_css("input#custom_source_environment")["value"]).to eq("bad name")
      expect(document.at_css("select#source_environment option[selected]")["value"]).to eq("__custom__")

      post project_project_links_path(backend), params: attributes.merge(custom_source_environment: "qa-west")
      expect(response).to have_http_status(:see_other)
      expect(ProjectLink.last.environment_pairs).to eq([ { "source" => "qa-west", "target" => "production" } ])
    end

    it "handles repeated submissions without a duplicate or second audit" do
      post project_project_links_path(backend), params: connection_params(android)

      expect {
        post project_project_links_path(backend), params: connection_params(android)
      }.not_to change(ProjectLinkAudit, :count)
      expect(response).to have_http_status(:unprocessable_content)
      expect(alert_text).to include("These projects are already linked. To match other environments, unlink them first.")
    end

    it "asks for a project when none was chosen" do
      post project_project_links_path(backend), params: { direction: "incoming" }

      expect(response).to have_http_status(:unprocessable_content)
      expect(document.at_css("h1").text).to eq("Which app sends requests to StoreStuff.app?")
      expect(alert_text).to include("Choose a project to link.")
    end

    it "rejects tampered, archived, self, and no-longer-managed project selections" do
      [ projects(:two), create(:project, :archived, user: owner), backend ].each do |peer|
        sign_in owner
        get settings_links_new_environments_project_path(backend), params: { peer_project_uuid: peer.uuid }
        expect(response).to have_http_status(:not_found)
        sign_in owner
        expect { post project_project_links_path(backend), params: connection_params(peer) }.not_to change(ProjectLink, :count)
        expect(response).to have_http_status(:not_found)
      end
      sign_in owner
      get settings_links_new_environments_project_path(backend), params: { peer_project_uuid: android.uuid }
      expect(response).to have_http_status(:ok)
      android.update!(user: users(:two))
      post project_project_links_path(backend), params: connection_params(android)
      expect(response).to have_http_status(:not_found)
    end

    it "rejects missing environments and an unknown direction" do
      expect {
        post project_project_links_path(backend), params: connection_params(android, source_environment: "", direction: "sideways")
      }.not_to change(ProjectLink, :count)
      expect(response).to have_http_status(:unprocessable_content)
    end
  end

  describe "unlinking" do
    it "removes the link, records it and says both projects keep their data" do
      connected = link(ios, backend)

      expect { delete project_project_link_path(backend, connected) }.to change(ProjectLink, :count).by(-1).and change(ProjectLinkAudit, :count).by(1)

      expect(response).to redirect_to(settings_links_project_path(backend))
      expect(flash[:settings_banner]).to include("title" => "StoreStuff iOS is no longer linked to StoreStuff.app", "detail" => a_string_including("Both projects keep their data"))
    end
  end

  it "is not found for a member, at every address" do
    connected = link(ios, backend)
    create(:project_membership, project: backend, user: users(:two))

    [
      [ :get, settings_links_project_path(backend) ], [ :get, settings_links_new_project_path(backend) ],
      [ :get, settings_links_new_environments_project_path(backend, peer_project_uuid: ios.uuid) ],
      [ :post, project_project_links_path(backend) ], [ :patch, correlation_setting_project_path(backend) ],
      [ :delete, project_project_link_path(backend, connected) ]
    ].each do |verb, path|
      sign_in users(:two)
      public_send(verb, path)
      expect(response).to have_http_status(:not_found), "#{verb} #{path}"
    end
    expect(connected.reload).to be_persisted
  end
end
