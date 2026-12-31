# frozen_string_literal: true

require "rails_helper"

# Set up email, its test, and putting the previous settings back.
RSpec.describe "Set up email", type: :request do
  include ActiveJob::TestHelper
  include_context "clean instance environment"

  let(:admin) { users(:one) }
  let(:server) { { "email.smtp_address" => "smtp.example.com", "email.smtp_port" => "587", "general.email_from" => "alerts@example.com" } }
  let(:sign_in_values) { { "email.smtp_username" => "mailer", "email.smtp_password" => "typed-password", "email.starttls" => "1" } }

  before do
    admin.update!(application_admin: true)
    sign_in admin
    allow(InstanceConfiguration::Runtime).to receive(:apply!)
  end

  def fill_server(values = server, provider: "smtp")
    patch admin_email_setup_step_path("server"), params: { provider: provider, settings: values }
  end

  def fill_sign_in(values = sign_in_values)
    patch admin_email_setup_step_path("sign-in"), params: { settings: values }
  end

  def check_and_test(recipient: "operator@example.com", **params)
    patch admin_email_setup_step_path("test"), params: { recipient: recipient, **params }
  end

  def banner
    Nokogiri::HTML(response.body).at_css(".st-banner")&.text&.squish
  end

  def field_error(id)
    Nokogiri::HTML(response.body).at_css("##{id}_error")&.text&.squish
  end

  it "takes the server, then the sign-in, and saves nothing before the last step" do
    get admin_email_setup_path
    expect(response).to redirect_to("/admin/email/setup/server")

    fill_server
    expect(response).to redirect_to("/admin/email/setup/sign-in")
    fill_sign_in
    expect(response).to redirect_to("/admin/email/setup/test")

    expect(InstanceSetting.count).to eq(0)
    get admin_email_setup_step_path("test")
    expect(page_text).to include("Connect to smtp.example.com", "Sign in as mailer", "Send one email directly from alerts@example.com", "Check, save and send test", "Save without testing")
    expect(response.body).not_to include("typed-password")
    expect(InstanceSettingDraft.pluck(:encrypted_value).join).not_to include("typed-password")
  end

  it "keeps what was typed when someone goes back, and forgets it when the task starts again" do
    fill_server
    get admin_email_setup_step_path("server")
    expect(response.body).to include('value="smtp.example.com"', 'value="alerts@example.com"')

    get admin_email_setup_path
    get admin_email_setup_step_path("server")
    expect(response.body).not_to include('value="smtp.example.com"')
  end

  it "keeps one administrator's typed values from another" do
    fill_server
    users(:two).update!(application_admin: true)
    sign_in users(:two)

    get admin_email_setup_step_path("server")

    expect(response.body).not_to include("smtp.example.com\"")
  end

  it "goes back to the sign-in when the test is opened without one" do
    get admin_email_setup_step_path("test")
    expect(response).to redirect_to("/admin/email/setup/sign-in")

    expect(InstanceConfiguration::Diagnostics).not_to receive(:call)
    check_and_test
    expect(response).to redirect_to("/admin/email/setup/sign-in")
  end

  it "works out the server's address from an Amazon SES region" do
    fill_server({ "email.ses_region" => "eu-west-1", "email.smtp_port" => "587", "general.email_from" => "alerts@example.com" }, provider: "ses")
    get admin_email_setup_step_path("sign-in")

    expect(page_text).to include("How does Logister sign in to email-smtp.eu-west-1.amazonaws.com?")
  end

  describe "the errors of each field" do
    {
      "no server" => [ { "email.smtp_address" => "" }, "setting_email_smtp_address_field", "Type the address of your mail server, such as smtp.example.com." ],
      "a server with its port" => [ { "email.smtp_address" => "smtp.example.com:587" }, "setting_email_smtp_address_field", "Type only the server’s name, such as smtp.example.com. The port has its own field." ],
      "a sender that is no address" => [ { "general.email_from" => "alerts" }, "setting_general_email_from_field", "Type an email address, such as alerts@example.com." ],
      "a port that is no number" => [ { "email.smtp_port" => "smtp" }, "setting_email_smtp_port_field", "Type a whole number from 1 to 65535." ]
    }.each do |case_name, (values, field, words)|
      it "refuses #{case_name}" do
        fill_server(server.merge(values))

        expect(response).to have_http_status(:unprocessable_content)
        expect(field_error(field)).to include(words)
        expect(InstanceSettingDraft.count).to eq(0)
      end
    end

    it "wants a username and a password" do
      fill_server
      fill_sign_in({ "email.smtp_username" => "", "email.smtp_password" => "" })

      expect(response).to have_http_status(:unprocessable_content)
      expect(field_error("setting_email_smtp_username_field")).to include("Type the username your provider gave you for SMTP.")
      expect(field_error("setting_email_smtp_password_field")).to include("Type the password your provider gave you for SMTP.")
    end

    it "wants the saved password again for a new server" do
      save_settings(:email, { "email.smtp_address" => "smtp.old.example.com", "email.smtp_username" => "mailer", "email.smtp_password" => "saved-password" })
      fill_server
      fill_sign_in({ "email.smtp_username" => "mailer", "email.smtp_password" => "" })

      expect(response).to have_http_status(:unprocessable_content)
      expect(field_error("setting_email_smtp_password_field")).to include("Type it again:", "a saved secret only goes where it was saved for.")
    end

    it "wants an address to send the test to" do
      fill_server
      fill_sign_in
      check_and_test(recipient: "nobody")

      expect(response).to have_http_status(:unprocessable_content)
      expect(field_error("recipient")).to include("Type the email address to send the test to. Nothing was checked or saved.")
    end
  end

  describe "check, save and send" do
    before do
      fill_server
      fill_sign_in
    end

    it "checks the typed values, saves them, sends one email and queues another" do
      tried = stub_checks(diagnostic(true))
      clear_enqueued_jobs

      expect { check_and_test }.to change { ActionMailer::Base.deliveries.size }.by(1)

      expect(tried.first).to include("email.smtp_address" => "smtp.example.com", "email.smtp_password" => "typed-password")
      expect(ActionMailer::MailDeliveryJob).to have_been_enqueued.exactly(:once)
      expect(ActionMailer::Base.deliveries.last.to).to eq([ "operator@example.com" ])
      expect(InstanceConfiguration.value("email.smtp_password")).to eq("typed-password")
      expect(InstanceSettingDraft.count).to eq(0)
      expect(InstanceConfiguration::ServiceChecks.latest("email")).to have_attributes(passed?: true, current?: true, checked_by: admin)

      expect(response).to redirect_to("/admin/email/setup/done")
      follow_redirect!
      expect(page_text).to include("Email is set up", "Email goes out through smtp.example.com, from alerts@example.com.",
                                   "One test email was sent straight to operator@example.com.",
                                   "A second one is in the job queue. Logister can’t see whether it arrives.",
                                   "Restart the web and worker processes.")
    end

    it "saves and sends nothing when the server refuses the sign-in, and offers that step" do
      stub_checks(diagnostic(false, error_class: "Net::SMTPAuthenticationError", smtp_status: "535"))

      expect { check_and_test }.not_to change { ActionMailer::Base.deliveries.size }

      expect(response).to have_http_status(:unprocessable_content)
      expect(banner).to include("The server didn’t accept the username and password", "The server answered with code 535.",
                                "Nothing was saved, so email is still off.")
      expect(Nokogiri::HTML(response.body).at_css(".st-banner a")["href"]).to eq("/admin/email/setup/sign-in")
      expect(InstanceSetting.count).to eq(0)
      expect(InstanceSettingDraft.count).to be_positive
    end

    it "says that email goes on as before when it was already set up" do
      save_settings(:email, { "email.smtp_address" => "smtp.example.com", "email.smtp_username" => "old", "email.smtp_password" => "old-password" })
      stub_checks(diagnostic(false, error_class: "Net::SMTPAuthenticationError", smtp_status: "535"))

      check_and_test

      expect(banner).to include("Nothing was saved, so email keeps sending with the settings you had.")
      expect(InstanceConfiguration.value("email.smtp_username")).to eq("old")
    end

    it "saves and sends nothing when the server can't be reached, and offers that step" do
      stub_checks(diagnostic(false, error_class: "Net::OpenTimeout"))

      check_and_test

      expect(banner).to include("Logister couldn’t connect to smtp.example.com", "Check the server’s address and port", "Nothing was saved")
      expect(Nokogiri::HTML(response.body).at_css(".st-banner a")["href"]).to eq("/admin/email/setup/server")
      expect(InstanceSetting.count).to eq(0)
    end

    it "says the new settings are in use when the test isn't sent, and puts the previous ones back" do
      InstanceSettingDraft.delete_all
      save_settings(:email, { "email.smtp_address" => "smtp.old.example.com", "email.smtp_username" => "old", "email.smtp_password" => "old-password" })
      fill_server
      fill_sign_in
      stub_checks(diagnostic(true))
      allow_any_instance_of(ActionMailer::MessageDelivery).to receive(:deliver_now).and_raise(Net::SMTPFatalError.new("550 mailer rejected"))

      check_and_test

      expect(response).to have_http_status(:unprocessable_content)
      expect(banner).to include("The test email wasn’t sent", "The new settings are saved and in use.", "Put previous settings back")
      expect(response.body).not_to include("550 mailer rejected")
      expect(InstanceConfiguration.value("email.smtp_address")).to eq("smtp.example.com")
      expect(InstanceConfiguration::ServiceChecks.latest("email")).to have_attributes(passed?: false, current?: true)

      get admin_settings_page_path("email")
      expect(banner).to include("The last test failed", "These settings are saved and in use.")

      post admin_email_restore_path
      expect(response).to redirect_to("/admin/email")
      expect(InstanceConfiguration.value("email.smtp_address")).to eq("smtp.old.example.com")
      expect(InstanceConfiguration.value("email.smtp_password")).to eq("old-password")
      follow_redirect!
      expect(banner).to include("The previous email settings are back in use", "send a test email to be sure")
    end

    it "does not offer to go back to having no email settings" do
      stub_checks(diagnostic(true))
      allow_any_instance_of(ActionMailer::MessageDelivery).to receive(:deliver_now).and_raise(Net::SMTPFatalError.new("550"))

      check_and_test

      expect(banner).to include("The test email wasn’t sent", "The settings are saved and in use. Check that the sender address is verified with your provider, then test again.")
      expect(response.body).not_to include(admin_email_restore_path)

      get admin_settings_page_path("email")
      expect(response.body).not_to include(admin_email_restore_path)
    end

    it "says so when there is nothing to put back" do
      InstanceSettingPreviousValue.delete_all

      post admin_email_restore_path

      expect(response).to redirect_to("/admin/email")
      expect(flash[:alert]).to eq("There are no previous email settings to put back.")
    end

    it "says so when the second email could not be queued" do
      stub_checks(diagnostic(true))
      allow_any_instance_of(ActionMailer::MessageDelivery).to receive(:deliver_later).and_raise(Redis::CannotConnectError)

      check_and_test

      expect(response).to have_http_status(:unprocessable_content)
      expect(banner).to include("The second test couldn’t be added to the job queue", "The first email was sent, so these settings are saved and work.")
    end

    it "saves without a test on request" do
      expect(InstanceConfiguration::Diagnostics).not_to receive(:call)

      expect { check_and_test(operation: "save") }.not_to change { ActionMailer::Base.deliveries.size }

      expect(response).to redirect_to("/admin/email")
      expect(InstanceConfiguration.value("email.smtp_address")).to eq("smtp.example.com")
      follow_redirect!
      expect(banner).to include("Email settings saved without a test", "Email shows as Not checked until a test passes.")
      expect(page_text).to include("Not checked")
    end

    it "shows the finish only after a test that was sent" do
      get admin_email_setup_step_path("done")

      expect(response).to redirect_to("/admin/email")
    end
  end

  describe "with settings from the environment" do
    it "shows a locked field with its variable and never takes a value for it" do
      ENV["SES_SMTP_ADDRESS"] = "smtp.deploy.example.com"

      get admin_email_setup_step_path("server")
      field = Nokogiri::HTML(response.body).at_css("#setting_email_smtp_address_field")
      expect(field["disabled"]).not_to be_nil
      expect(field["value"]).to eq("smtp.deploy.example.com")
      expect(page_text).to include("Your environment sets this with SES_SMTP_ADDRESS")

      fill_server
      fill_sign_in
      stub_checks(diagnostic(true))
      check_and_test

      expect(InstanceSetting.where(key: "email.smtp_address")).to be_empty
      expect(InstanceConfiguration.value("email.smtp_address")).to eq("smtp.deploy.example.com")
    end
  end

  describe "sending a test with the settings in use" do
    before { save_settings(:email, server.merge(sign_in_values)) }

    def send_test(recipient: "operator@example.com")
      post admin_email_test_path, params: { recipient: recipient }
    end

    it "sends both and says what Logister can't know" do
      stub_checks(diagnostic(true))
      get admin_email_test_path
      expect(response.body).to include(%(value="#{admin.email}"))
      clear_enqueued_jobs

      expect { send_test }.to change { ActionMailer::Base.deliveries.size }.by(1)
      expect(ActionMailer::MailDeliveryJob).to have_been_enqueued.exactly(:once)

      expect(response).to redirect_to("/admin/email")
      follow_redirect!
      expect(banner).to include("The test email was sent", "a second one is in the job queue", "Logister can’t see that.")
      expect(page_text).to include("The last test passed just now.")
    end

    it "wants an address" do
      send_test(recipient: "")

      expect(response).to have_http_status(:unprocessable_content)
      expect(field_error("recipient")).to include("Type the email address to send the test to. No email was sent.")
    end

    it "sends nothing when the server doesn't accept the sign-in" do
      stub_checks(diagnostic(false, error_class: "Net::SMTPAuthenticationError"))

      expect { send_test }.not_to change { ActionMailer::Base.deliveries.size }

      expect(response).to have_http_status(:unprocessable_content)
      expect(banner).to include("The server didn’t accept the username and password", "The server refused the sign-in.", "No email was sent, and the saved settings didn’t change.")
    end

    it "says so when the server takes the sign-in but not the email" do
      stub_checks(diagnostic(true))
      allow_any_instance_of(ActionMailer::MessageDelivery).to receive(:deliver_now).and_raise(Net::SMTPFatalError.new("554"))

      send_test

      expect(banner).to include("The test email wasn’t sent", "The server took the sign-in but not the email. The saved settings didn’t change.")
    end

    it "says so when the queue can't be reached" do
      stub_checks(diagnostic(true))
      allow_any_instance_of(ActionMailer::MessageDelivery).to receive(:deliver_later).and_raise(Redis::CannotConnectError)

      send_test

      expect(banner).to include("The second test couldn’t be added to the job queue", "so the settings work")
    end
  end
end
