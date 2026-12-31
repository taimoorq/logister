# frozen_string_literal: true

require "rails_helper"
require "nokogiri"

RSpec.describe "Project memberships", type: :request do
  let(:owner) { create(:user) }
  let(:project) { create(:project, user: owner, name: "Harbor API") }

  def document
    Nokogiri::HTML.parse(response.body)
  end

  def person(role: :viewer, **attributes)
    create(:user, **attributes).tap { |user| create(:project_membership, project: project, user: user, role: role) }
  end

  def membership_of(user)
    project.project_memberships.find_by!(user: user)
  end

  def invite(email, role: "viewer", **params)
    post project_project_memberships_path(project), params: { project_membership: { email: email, role: role }, **params }
  end

  describe "the People page" do
    before { sign_in owner }

    it "lists everyone with their role, open issues and a way to remove them" do
      sam = person(role: :admin, email: "sam@example.com", name: "Sam Reyes")
      create_list(:error_group, 2, project: project, assignee: sam, assigned_by: owner)
      create(:error_group, project: project)

      get settings_people_project_path(project)

      expect(document.at_css(".st-lead").text).to include("2 people can open Harbor API.")
      row = document.at_css("##{ActionView::RecordIdentifier.dom_id(membership_of(sam))}")
      expect(row.text).to include("sam@example.com", "Sam Reyes", "2 open issues assigned")
      expect(row.at_css("a")["href"]).to eq(inbox_project_path(project, filter: "unresolved", assignee: sam.uuid))
      expect(row.at_css("select option[selected]")["value"]).to eq("admin")
      expect(row.at_css("select")["aria-label"]).to eq("Role of sam@example.com")
      totals = document.css(".st-row").to_h { |item| [ item.at_css(".st-row-title").text.strip, item.at_css(".st-row-value")&.text&.strip ] }
      expect(totals).to include("Open now" => "3", "Assigned to someone" => "2", "Unassigned" => "1")
    end

    it "says in the dialog what removing someone unassigns and what stays, with their numbers" do
      sam = person(email: "sam@example.com", name: "Sam Reyes")
      create_list(:error_group, 4, project: project, assignee: sam, assigned_by: owner)
      create_list(:error_group, 2, project: project, assignee: sam, assigned_by: owner, status: :resolved)
      create(:api_key, project: project, user: sam)

      get settings_people_project_path(project)

      form = document.at_css("form[action='#{project_project_membership_path(project, membership_of(sam))}'][data-confirm-dialog]")
      dialog = document.at_css("##{form['data-confirm-dialog']}")
      expect(dialog.text.squish).to include(
        "Remove sam@example.com from Harbor API?",
        "Sam Reyes can no longer open Harbor API or get its alerts.",
        "Their 4 open and 2 closed issues go back to unassigned.",
        "Their Logister account, their other projects and everything they wrote here.",
        "The 1 active API key they created keeps working until someone revokes it.",
        "Keep Sam Reyes", "Remove Sam Reyes"
      )
    end

    it "reads everyone's numbers with the same few queries however many people there are" do
      queries = lambda do
        count = 0
        counter = ->(*, payload) { count += 1 unless payload[:name].in?([ "SCHEMA", "TRANSACTION" ]) }
        ActiveSupport::Notifications.subscribed(counter, "sql.active_record") { get settings_people_project_path(project) }
        count
      end
      person
      queries.call # warms what the app remembers between requests
      few = queries.call
      4.times { person }

      expect(queries.call).to eq(few)
    end
  end

  describe "the invite task" do
    before { sign_in owner }

    it "asks for an address and a role, and offers a way out" do
      get settings_people_invite_project_path(project)

      expect(document.at_css("h1").text).to eq("Invite someone to Harbor API")
      expect(document.at_css("input[name='project_membership[role]'][checked]")["value"]).to eq("viewer")
      expect(document.at_css(".st-task-exit")["href"]).to eq(settings_people_project_path(project))
      expect(document.css(".st-task-crumbs a").map { |link| link.text.strip }).to eq([ "Harbor API", "Settings", "People" ])
    end

    it "adds the person with the chosen role and says what happens next" do
      lee = create(:user, email: "lee@example.com")

      invite("lee@example.com", role: "admin")

      expect(response).to redirect_to(settings_people_project_path(project))
      expect(membership_of(lee)).to be_admin
      follow_redirect!
      expect(document.at_css(".st-banner").text.squish).to include("lee@example.com can now open Harbor API as an admin", "My notifications")
    end

    it "finds the person whatever the case and spacing of the address" do
      lee = create(:user, email: "lee@example.com")

      invite(" LEE@example.com ")

      expect(project.members).to include(lee)
    end

    it "gives an unknown address and an unconfirmed account the same answer" do
      create(:user, email: "waiting@example.com", confirmed_at: nil)

      screens = %w[nobody@example.com waiting@example.com].map do |email|
        expect { invite(email) }.not_to change(ProjectMembership, :count)
        expect(response).to have_http_status(:unprocessable_content)
        expect(document.at_css("input[name='project_membership[email]']")["value"]).to eq(email)
        document.at_css("main").text.squish
      end

      expect(screens.uniq.size).to eq(1)
      expect(document.at_css("[role='alert']").text.squish).to include(
        "Harbor API wasn’t shared with that address",
        "Nothing changed. Check the spelling, and make sure they have signed up and confirmed their email."
      )
    end

    it "offers the sign-up link only while people can sign up" do
      invite("nobody@example.com")
      expect(document.at_css("[role='alert'] [data-copy-text-value]")["data-copy-text-value"]).to eq(new_user_registration_url)

      allow_any_instance_of(RegistrationPolicy).to receive(:sign_up_available?).and_return(false)
      invite("nobody@example.com")
      expect(document.at_css("[data-copy-text-value]")).to be_nil
      expect(document.text).to include("New accounts are closed on this Logister.")
    end

    it "says so when the person is the owner or already has access" do
      invite(owner.email)
      expect(response).to have_http_status(:unprocessable_content)
      expect(document.at_css(".st-banner").text).to include("You already own Harbor API", "Nothing changed.")

      sam = person(email: "sam@example.com")
      expect { invite("sam@example.com", role: "admin") }.not_to change(ProjectMembership, :count)
      expect(document.at_css(".st-banner").text).to include("sam@example.com already has access to Harbor API")
      expect(membership_of(sam)).to be_viewer
    end

    it "keeps the setup guide's one-sentence answer when the form sits there" do
      invite("nobody@example.com", setup_return: "team/teammates")

      expect(response).to redirect_to(setup_step_project_path(project, group: "team", step: "teammates"))
      expect(flash[:alert]).to eq(ProjectMembershipsController::SHARE_FAILED_MESSAGE)
    end

    it "lets a project admin invite" do
      sign_in person(role: :admin)
      lee = create(:user, email: "lee@example.com")

      invite("lee@example.com")

      expect(response).to redirect_to(settings_people_project_path(project))
      expect(project.members).to include(lee)
    end

    it "does not let a member invite" do
      member = person
      sign_in member

      expect { invite(create(:user).email) }.not_to change(ProjectMembership, :count)
      expect(response).to have_http_status(:not_found)
    end
  end

  describe "changing a role" do
    let(:sam) { person(name: "Sam Reyes") }

    def change_role(user, role, **options)
      patch project_project_membership_path(project, membership_of(user)), params: { project_membership: { role: role } }, **options
    end

    it "saves at once and says so in the row" do
      sign_in owner
      change_role(sam, "admin", as: :turbo_stream)

      expect(response).to have_http_status(:success)
      expect(response.body).to include("#{ActionView::RecordIdentifier.dom_id(membership_of(sam))}_status", "Saved. Sam Reyes can now manage keys and people")
      expect(membership_of(sam)).to be_admin

      change_role(sam, "viewer", as: :turbo_stream)
      expect(response.body).to include("Sam Reyes can now view and triage, but not manage")
    end

    it "goes back to the page without Turbo" do
      sign_in owner
      change_role(sam, "admin")

      expect(response).to redirect_to(settings_people_project_path(project))
    end

    it "says a change that was refused was not saved" do
      sign_in owner
      sam
      allow_any_instance_of(ProjectMembership).to receive(:update).and_return(false)

      change_role(sam, "admin", as: :turbo_stream)

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Not saved. Reload the page and choose the role again.")
    end

    it "is not open to a member" do
      sign_in sam
      change_role(sam, "admin")

      expect(response).to have_http_status(:not_found)
      expect(membership_of(sam)).to be_viewer
    end
  end

  describe "removing a person" do
    let(:sam) { person(email: "sam@example.com") }

    def remove(user, **params)
      delete project_project_membership_path(project, membership_of(user)), params: params
    end

    it "unassigns open and closed issues, as the banner says" do
      issue = create(:error_group, project: project, assignee: sam, assigned_by: owner)
      closed = create(:error_group, project: project, assignee: sam, assigned_by: owner, status: :resolved)
      sign_in owner

      remove(sam)

      expect(response).to redirect_to(settings_people_project_path(project))
      expect([ issue, closed ].map { |group| group.reload.assigned_user_id }).to eq([ nil, nil ])
      follow_redirect!
      expect(document.at_css(".st-banner").text.squish).to include("sam@example.com no longer has access to Harbor API", "1 open and 1 closed issue went back to unassigned.")
    end

    it "sends an admin who removes themselves to their projects" do
      sam = person(role: :admin)
      sign_in sam

      remove(sam)

      expect(response).to redirect_to(projects_path)
      expect(flash[:notice]).to include("You no longer have access to Harbor API")
      expect(project.members).not_to include(sam)
    end

    it "goes back to the setup guide when it was asked there" do
      sign_in owner
      remove(sam, setup_return: "team/teammates")

      expect(response).to redirect_to(setup_step_project_path(project, group: "team", step: "teammates"))
    end

    it "is not open to a member" do
      sign_in sam

      expect { remove(sam) }.not_to change(ProjectMembership, :count)
      expect(response).to have_http_status(:not_found)
    end
  end
end
