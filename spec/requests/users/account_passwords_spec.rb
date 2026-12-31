# frozen_string_literal: true

require "rails_helper"
require "nokogiri"

RSpec.describe "The Change password task", type: :request do
  let(:password) { "correct-horse-battery" }
  let(:new_password) { "a-brand-new-password" }
  let(:user) { create(:user, email: "dana@example.com", password: password, password_confirmation: password) }

  def document
    Nokogiri::HTML.parse(response.body)
  end

  def change(current_password: password, password: new_password, password_confirmation: new_password)
    patch account_password_path, params: { user: { current_password:, password:, password_confirmation: }.compact }
  end

  def start_browser
    open_session do |browser|
      browser.post user_session_path, params: { user: { email: user.email, password: password }, "cf-turnstile-response" => "mocked" }
    end
  end

  it "asks for the current password, then the new one twice, with one way out" do
    sign_in user
    get account_password_path

    expect(response).to have_http_status(:ok)
    expect(document.at_css("h1").text).to eq("Change your password")
    expect(document.css("label").map(&:text)).to eq([ "Current password", "New password", "New password again" ])
    expect(document.css("input[type=password]").map { |input| [ input["autocomplete"], input["value"] ] })
      .to eq([ [ "current-password", nil ], [ "new-password", nil ], [ "new-password", nil ] ])
    expect(document.at_css("#account_password_help").text).to eq("At least 12 characters.")
    expect(document.at_css("a.st-task-exit")["href"]).to eq(account_path)
    expect(document.at_css("a.st-task-exit").text.squish).to eq("Exit to My account")
    expect(document.at_css(".st-task-primary button").text).to eq("Change password")
    # A task hides the app's navigation, and one step needs no stepper.
    expect(document.at_css("#nav-menu-panel, .st-stepper")).to be_nil
  end

  it "changes the password, keeps this browser and the command line, and ends every other browser" do
    here = start_browser
    elsewhere = start_browser
    token = create(:cli_access_token, user: user)

    perform_enqueued_jobs do
      here.patch account_password_path, params: { user: { current_password: password, password: new_password, password_confirmation: new_password } }
    end

    expect(here.response.location).to end_with(account_path)
    here.follow_redirect!
    expect(here.response).to have_http_status(:ok)
    expect(Nokogiri::HTML.parse(here.response.body).at_css(".st-banner-success").text.squish)
      .to eq("Your password is changed You stay signed in here, and every other browser is signed out. " \
             "1 command line session stays signed in: sign out below any you don’t recognise.")
    elsewhere.get account_path
    expect(elsewhere.response.location).to end_with(new_user_session_path)
    expect(token.reload).to be_active
    expect(user.reload.valid_password?(new_password)).to be(true)
    expect(ActionMailer::Base.deliveries.map(&:subject)).to include("Password Changed")
  end

  {
    "a wrong current password" => [ { current_password: "not-the-password" }, "current_password", "That isn’t your current password. Nothing was changed." ],
    "no current password" => [ { current_password: "" }, "current_password", "Type your current password. Nothing was changed." ],
    "no new password" => [ { password: "", password_confirmation: "" }, "password", "Type a new password. Nothing was changed." ],
    "a new password of 11 characters" => [ { password: "elevenchars", password_confirmation: "elevenchars" }, "password", "Use at least 12 characters. Nothing was changed." ],
    "a new password of 129 characters" => [ { password: "a" * 129, password_confirmation: "a" * 129 }, "password", "Use at most 128 characters. Nothing was changed." ],
    "two new passwords that differ" => [ { password_confirmation: "a-brand-new-passwort" }, "password_confirmation", "This doesn’t match the new password. Type both again. Nothing was changed." ],
    "no second new password at all" => [ { password_confirmation: nil }, "password_confirmation", "This doesn’t match the new password. Type both again. Nothing was changed." ]
  }.each do |attempt, (fields, refused_field, message)|
    it "refuses #{attempt} beside the field, and changes nothing" do
      sign_in user
      change(**fields)

      expect(response).to have_http_status(:unprocessable_content)
      expect(user.reload.valid_password?(password)).to be(true)
      input = document.at_css("#user_#{refused_field}")
      expect(input["aria-invalid"]).to eq("true")
      error = document.at_css("##{input['aria-describedby'].split.first}")
      expect(error.text).to eq(message)
      expect(error["role"]).to eq("alert")
      expect(error["data-landing-target"]).to eq("message")
      expect(document.css("input[aria-invalid]").size).to eq(1)
      expect(document.css("input[type=password]").map { |field| field["value"] }).to all(be_nil)
    end
  end

  it "says once that nothing was changed when several fields are refused" do
    sign_in user
    change(current_password: "nope", password: "short", password_confirmation: "shorter")

    expect(document.css(".st-field-error").map(&:text)).to eq([
      "That isn’t your current password. Nothing was changed.",
      "Use at least 12 characters.",
      "This doesn’t match the new password. Type both again."
    ])
    expect(document.css("[data-landing-target='message']").size).to eq(1)
  end

  it "says what to fix when something else on the account is in the way" do
    sign_in user
    user.update_columns(name: "x" * 101)
    change

    expect(response).to have_http_status(:unprocessable_content)
    expect(document.at_css(".st-banner-danger").text.squish).to include("Your password was not changed", "Name is too long", "Open My account")
    expect(user.reload.valid_password?(password)).to be(true)
  end

  it "keeps passwords out of the log" do
    filter = ActiveSupport::ParameterFilter.new(Rails.application.config.filter_parameters)
    filtered = filter.filter("user" => { "current_password" => password, "password" => new_password, "password_confirmation" => new_password })

    expect(filtered["user"].values.uniq).to eq([ "[FILTERED]" ])
  end

  it "is closed to someone signed out" do
    get account_password_path
    expect(response).to redirect_to(new_user_session_path)

    change
    expect(response).to redirect_to(new_user_session_path)
    expect(user.reload.valid_password?(password)).to be(true)
  end
end
