# frozen_string_literal: true

require "rails_helper"

RSpec.describe InstanceConfiguration::ServiceChecks, type: :model do
  include_context "clean instance environment"

  let(:admin) { users(:one) }

  def save(section, values)
    InstanceConfiguration.save_section!(section, values: values, clear_keys: [], actor: admin)
  end

  def result(success: true, summary: "SMTP authentication succeeded.", details: {})
    InstanceConfiguration::Diagnostics::Result.new(success: success, summary: summary, details: details)
  end

  def record(section, overrides: {}, actor: admin, **result_options)
    described_class.record!(
      section,
      result: result(**result_options),
      fingerprint: InstanceConfiguration.fingerprint(section, overrides: overrides),
      actor: actor,
      request_id: "request-1",
      destination_host: "smtp.example.com"
    )
  end

  it "says a service has never been checked" do
    expect(described_class.latest("email")).to be_nil
    expect(described_class.latest_by_service).to eq({})
  end

  it "records when a service was checked, by whom and how it went" do
    save("email", "email.smtp_address" => "smtp.example.com", "email.smtp_password" => "saved-password")

    freeze_time do
      record("email")

      expect(described_class.latest("email")).to have_attributes(
        service: "email",
        passed?: true,
        failed?: false,
        summary: "SMTP authentication succeeded.",
        checked_at: Time.current,
        checked_by: admin,
        destination_host: "smtp.example.com",
        current?: true
      )
    end
  end

  it "keeps the record in the change history, without a value or the settings fingerprint" do
    save("email", "email.smtp_address" => "smtp.example.com", "email.smtp_password" => "saved-password")
    fingerprint = InstanceConfiguration.fingerprint("email")

    change = record("email")

    expect(change).to have_attributes(key: "section.email", action: "test_passed", actor: admin, request_id: "request-1")
    expect(change.details).to include("section" => "email", "summary" => "SMTP authentication succeeded.", "destination_host" => "smtp.example.com")
    expect(change.details.fetch("settings_digest")).to match(/\A\h{64}\z/)
    expect(change.details.to_json).not_to include("saved-password", fingerprint)
  end

  it "reads the latest check, whichever way it went" do
    record("email")
    travel 1.minute
    record("email", success: false, summary: "The Email check failed.")

    expect(described_class.latest("email")).to have_attributes(passed?: false, summary: "The Email check failed.", current?: true)
    expect(described_class.latest_by_service.keys).to eq([ "email" ])
  end

  it "does not count a check of values that were never saved as a check of the settings in effect" do
    record("email", overrides: { "email.smtp_address" => "smtp.candidate.example.com" })

    expect(described_class.latest("email")).to have_attributes(passed?: true, current?: false)
  end

  it "stops counting a check once a saved setting changes" do
    record("email")

    expect { save("email", "email.smtp_port" => "2525") }
      .to change { described_class.latest("email").current? }.from(true).to(false)
  end

  it "stops counting a check once the environment changes a setting" do
    record("email")

    expect { ENV["SES_SMTP_PORT"] = "2525" }
      .to change { described_class.latest("email").current? }.from(true).to(false)
  end

  it "stops counting a check of email once the sender address changes" do
    record("email")
    record("general")

    expect { save("general", "general.email_from" => "new-sender@example.com") }
      .to change { described_class.latest("email").current? }.from(true).to(false)
  end

  it "keeps counting a check of email when another General setting changes" do
    record("email")

    expect { save("general", "general.docs_url" => "https://errors.example.com/docs") }
      .not_to change { described_class.latest("email").current? }.from(true)
  end

  it "keeps the few details of a check that later pages need, and nothing else" do
    record("background_jobs", details: { "sidekiq_processes" => 2, "redis_reachable" => true, "queues" => { "default" => { "size" => 3 } } })
    record("clickhouse", success: false, details: { "healthy" => true, "ready" => true, "ready_for_reads" => false, "database" => "logister" })
    record("email", details: { "smtp" => "reachable" })

    checks = described_class.latest_by_service
    expect(checks.fetch("background_jobs").facts).to eq("sidekiq_processes" => 2)
    expect(checks.fetch("clickhouse").facts).to eq("healthy" => true, "ready" => true, "ready_for_reads" => false)
    expect(checks.fetch("email").facts).to eq({})
  end

  it "keeps the check when the person who ran it is deleted" do
    actor = create(:user)
    record("email", actor: actor)
    actor.destroy!

    expect(described_class.latest("email")).to have_attributes(passed?: true, checked_by: nil)
  end

  describe "a check recorded before checks kept a settings digest" do
    def record_legacy(action)
      InstanceConfiguration.audit!(key: "section.general", action: action, actor: admin, details: { "section" => "general", "summary" => "Checked." })
    end

    it "still counts a pass while the setup step it verified matches today's settings" do
      record_legacy("test_passed")
      step = Installation.current.step_for("general")
      step.mark_verified!(fingerprint: InstanceConfiguration.fingerprint("general"), user: admin)

      expect(described_class.latest("general")).to have_attributes(passed?: true, current?: true)

      save("general", "general.public_url" => "https://errors.example.com")
      expect(described_class.latest("general")).to have_attributes(passed?: true, current?: false)
    end

    it "does not count a pass with no verified setup step, or a failure" do
      record_legacy("test_passed")
      expect(described_class.latest("general")).to have_attributes(passed?: true, current?: false)

      travel 1.minute
      record_legacy("test_failed")
      expect(described_class.latest("general")).to have_attributes(passed?: false, current?: false)
    end
  end
end
