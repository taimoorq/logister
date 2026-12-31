# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Instance users", type: :request do
  include ActiveJob::TestHelper

  let(:admin) { users(:one) }

  before do
    admin.update!(application_admin: true)
    sign_in admin
  end

  def rows
    Nokogiri::HTML(response.body).css("main a.st-row-link[href^='/admin/users/']")
  end

  def banner
    Nokogiri::HTML(response.body).at_css("main .st-banner")&.text&.squish
  end

  def unconfirmed(**attributes)
    create(:user, confirmed_at: nil, confirmation_sent_at: Time.current, confirmation_token: SecureRandom.hex, **attributes)
  end

  def dialog
    Nokogiri::HTML(response.body).at_css("dialog#delete_user")
  end

  describe "the list" do
    it "pages through people in both directions and counts only the projects they own" do
      time = Time.current
      people = create_list(:user, 52, name: "Directory sample", created_at: time)
      newest = people.last
      create_list(:project, 2, user: newest)

      get admin_users_path, params: { q: "Directory sample" }
      expect(response).to have_http_status(:ok)
      expect(rows.size).to eq(50)
      expect(rows.first.at_css(".st-row-title").text.strip).to eq(newest.email)
      expect(rows.first.text.squish).to include("Directory sample · 2 projects · joined")
      first_page = rows.map { |row| row["href"] }

      older = Nokogiri::HTML(response.body).css("nav[aria-label='Pagination'] a").find { |link| link.text.strip == "Older" }
      get older["href"]
      expect(rows.map { |row| row.at_css(".st-row-title").text.strip }).to eq(people.first(2).reverse.map(&:email))

      newer = Nokogiri::HTML(response.body).css("nav[aria-label='Pagination'] a").find { |link| link.text.strip == "Newer" }
      get newer["href"]
      expect(rows.map { |row| row["href"] }).to eq(first_page)
    end

    it "opens with how many people there are and who is waiting" do
      waiting = unconfirmed(email: "sam@example.com", name: "Sam Ortiz")

      get admin_users_path
      expect(page_text).to include("#{User.count} people have an account on this Logister. 1 hasn’t confirmed their email yet.")
      row = rows.find { |candidate| candidate.text.include?("sam@example.com") }
      expect(row.text).to include("Awaiting confirmation")
      expect(rows.find { |candidate| candidate.text.include?(admin.email) }.text).to include("Logister admin")

      get admin_users_path, params: { waiting: 1 }
      expect(rows.map { |candidate| candidate["href"] }).to eq([ admin_user_path(waiting) ])
    end

    it "finds people by email or name, whatever the case, and treats % as a character" do
      create(:user, email: "dana@example.com", name: "Dana Kim")

      get admin_users_path, params: { q: "DANA K" }
      expect(rows.size).to eq(1)

      get admin_users_path, params: { q: "%" }
      expect(rows).to be_empty
      expect(page_text).to include("Nobody matches", "Check the spelling, or search for part of the email address.")
    end
  end

  describe "a person's page" do
    it "opens with the next step for someone who is waiting" do
      sam = unconfirmed(name: "Sam Ortiz")
      save_settings(:email, { "email.smtp_username" => "user", "email.smtp_password" => "secret" })

      get admin_user_path(sam)

      card = Nokogiri::HTML(response.body).at_css(".st-next").text.squish
      expect(card).to include("Next step", "Confirm this account", "Confirm for Sam", "Send the email again")
      expect(page_text).to include("Sam can’t sign in until the email address is confirmed.")
    end

    it "offers no email that could not arrive" do
      sam = unconfirmed(name: "Sam Ortiz")
      InstanceSetting.where(key: %w[email.smtp_username email.smtp_password]).delete_all
      get admin_user_path(sam)

      card = Nokogiri::HTML(response.body).at_css(".st-next").text.squish
      expect(card).to include("Email isn’t set up, so the confirmation email can’t arrive.", "Confirm for Sam")
      expect(card).not_to include("Send the email again")
    end

    it "shows what someone has, with no next step once they are confirmed" do
      sam = create(:user, name: "Sam Ortiz")
      owned = create(:project, user: sam, name: "Billing API")
      create(:api_key, user: sam, project: owned, name: "Backup key")
      create(:project_membership, user: sam, project: projects(:one), role: "viewer")

      get admin_user_path(sam)

      expect(Nokogiri::HTML(response.body).at_css(".st-next")).to be_nil
      expect(page_text).to include("What Sam has", "Projects they own Billing API", "#{projects(:one).name} · member", "API keys they hold 1", "Backup key", sam.uuid)
    end

    it "does not find someone who isn't there" do
      get admin_user_path("nothing")

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "confirming" do
    it "confirms someone and says that nobody told them" do
      sam = unconfirmed(name: "Sam Ortiz")

      patch confirm_admin_user_path(sam)

      expect(response).to redirect_to(admin_user_path(sam))
      expect(sam.reload).to be_confirmed
      follow_redirect!
      expect(banner).to include("Sam can sign in now", "Logister sent no email about it, so let them know yourself.")
    end

    it "sends the email again" do
      sam = unconfirmed(email: "sam@example.com", name: "Sam Ortiz")

      expect { post resend_confirmation_admin_user_path(sam) }.to have_enqueued_job(ActionMailer::MailDeliveryJob)

      expect(response).to redirect_to(admin_user_path(sam))
      follow_redirect!
      expect(banner).to include("The confirmation email is on its way to sam@example.com", "Sam can sign in after opening its link.")
    end

    it "does neither for someone who is confirmed already" do
      dana = create(:user, name: "Dana Kim")

      expect { post resend_confirmation_admin_user_path(dana) }.not_to have_enqueued_job(ActionMailer::MailDeliveryJob)
      expect(response).to redirect_to(admin_user_path(dana))
      patch confirm_admin_user_path(dana)
      follow_redirect!
      expect(banner).to include("Dana’s email address was already confirmed", "Nothing changed.")
    end
  end

  describe "deleting an account" do
    let(:sam) { create(:user, name: "Sam Ortiz", email: "sam@example.com") }

    it "says what goes and what stays, then deletes the account" do
      create(:project_membership, user: sam, project: projects(:one), role: "viewer")
      get admin_user_path(sam)

      expect(dialog.text.squish).to include("Delete sam@example.com?", "Sam’s sign-in, their notification choices and their command line sessions.",
                                            "Sam loses access to #{projects(:one).name}.", "#{projects(:one).name} and everything in it.", "Keep account", "Delete account")
      expect(dialog.at_css("input[type='text']")).to be_nil

      expect { delete admin_user_path(sam) }.to change(User, :count).by(-1)
      expect(response).to redirect_to(admin_users_path)
      follow_redirect!
      expect(banner).to include("The account sam@example.com was deleted")
    end

    it "says that working API keys in other people's projects pass to the owners" do
      create(:project_membership, user: sam, project: projects(:one), role: "viewer")
      create(:api_key, :revoked, user: sam, project: projects(:one))
      get admin_user_path(sam)
      expect(dialog.text).not_to include("API key")

      create(:api_key, user: sam, project: projects(:one))
      get admin_user_path(sam)
      expect(dialog.text.squish).to include("Changes Sam loses access to #{projects(:one).name}. 1 API key passes to its project’s owner and keeps working, so the owner may want to replace it.",
                                            "Stays #{projects(:one).name} and everything in it.")

      create(:api_key, user: sam, project: projects(:one))
      get admin_user_path(sam)
      expect(dialog.text.squish).to include("2 API keys pass to the owners of their projects and keep working, so the owners may want to replace them.")
    end

    it "keeps the keys and events the person added to someone else's project" do
      project = projects(:one)
      key = create(:api_key, project: project, user: sam)
      event = create(:ingest_event, project: project, api_key: key)

      delete admin_user_path(sam)

      expect(response).to redirect_to(admin_users_path)
      expect(User.exists?(sam.id)).to be(false)
      expect(key.reload).to have_attributes(user: project.user, active?: true)
      expect(IngestEvent.where(id: event.id)).to exist
    end

    it "deletes someone's projects first and only after the typed phrase" do
      project = create(:project, user: sam, name: "Billing API")
      get admin_user_path(sam)
      expect(dialog.text.squish).to include("Billing API, with 0 issues and 0 events and traces.", "That project stops receiving data right away.",
                                            "Sam’s account, until the project is gone. Then come back here to delete it.", "Delete 1 project")
      expect(dialog.at_css("input[type='text']")).to be_present

      expect { delete admin_user_path(sam) }.not_to change(ProjectPurge, :count)
      expect(flash[:alert]).to eq("Nothing was deleted. Sam owns 1 project. Check what would be deleted, then confirm again.")

      clear_enqueued_jobs
      expect { delete admin_user_path(sam), params: { confirmed: "delete 1 project" } }
        .to change(ProjectPurge, :count).by(1).and change(User, :count).by(0)
      expect(ProjectPurgeJob).to have_been_enqueued
      expect(project.reload).to be_purge_pending
      expect(response).to redirect_to(admin_user_path(sam))
      follow_redirect!
      expect(banner).to include("Billing API is being deleted", "Come back here to delete the account when it is gone.")
      expect(page_text).to include("1 project still being deleted")
      expect(dialog).to be_nil
    end

    it "deletes nothing when the person got another project after the page was shown" do
      create_list(:project, 2, user: sam)

      expect { delete admin_user_path(sam), params: { confirmed: "delete 1 project" } }.not_to change(ProjectPurge, :count)

      expect(flash[:alert]).to include("Nothing was deleted. Sam owns 2 projects.")
    end

    it "offers to start again when deleting a project stopped, and leaves one that is under way alone" do
      stopped, under_way = create_list(:project, 2, user: sam)
      delete admin_user_path(sam), params: { confirmed: "delete 2 projects" }
      ProjectPurge.find_by!(source_project_id: under_way.id).update!(status: "running")

      ProjectPurge::STOPPED_STATUSES.each do |status|
        ProjectPurge.find_by!(source_project_id: stopped.id).update!(status: status)
        get admin_user_path(sam)
        expect(page_text).to include("Deleting their projects stopped before everything was gone. Start it again; what is gone stays gone.")
        expect(dialog).to be_present

        delete admin_user_path(sam), params: { confirmed: "delete 2 projects" }
        expect(ProjectPurge.find_by!(source_project_id: stopped.id).status).to eq("tombstoned")
        expect(ProjectPurge.find_by!(source_project_id: under_way.id).status).to eq("running")
      end
    end

    describe "when it can't be done" do
      def expect_blocked(person, *words)
        get admin_user_path(person)
        expect(page_text).to include("This account can’t be deleted", *words)
        expect(dialog).to be_nil

        expect { delete admin_user_path(person), params: { confirmed: "delete 1 project" } }.not_to change { [ User.count, ProjectPurge.count ] }
        expect(response).to redirect_to(admin_user_path(person))
        expect(flash[:alert]).to start_with("Nothing was deleted. #{words.first}")
      end

      it "explains your own account" do
        expect_blocked(admin, "This is your own account.", "Another Logister admin can delete it.")
      end

      it "explains the account that claimed the installation, and keeps its projects" do
        create(:project, user: sam)
        Installation.current.update!(claimed_by_user: sam, claimed_at: Time.current)

        expect_blocked(sam, "Sam set up this Logister, and it stays linked to their account.", "so the account has to stay.")
      end

      it "explains what still names someone and how to change that" do
        Installation.current.step_for("general").mark_verified!(fingerprint: "x", user: sam)

        expect_blocked(sam, "Other records still name Sam.", "They ran the last check of a service in instance settings. Run that check again yourself first.")
      end

      it "has words for every kind of record that can name someone" do
        expect(InstancePeopleHelper::REFERENCING_WORDS.keys).to match_array(UserDeletionSummary::REFERENCING_RECORDS.keys)
      end

      it "keeps the account when the database finds another record" do
        sam
        allow_any_instance_of(User).to receive(:destroy!).and_raise(ActiveRecord::InvalidForeignKey)

        delete admin_user_path(sam)

        expect(flash[:alert]).to eq("Nothing was deleted. Other records still name Sam, so the account has to stay.")
        expect(User.exists?(sam.id)).to be(true)
      end
    end
  end
end
