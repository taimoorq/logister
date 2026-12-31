# frozen_string_literal: true

require "rails_helper"

RSpec.describe InstanceConfiguration::EmailTest, type: :model do
  include_context "clean instance environment"
  include ActiveJob::TestHelper

  before do
    allow(InstanceConfiguration::Runtime).to receive(:apply!)
    save_settings(:email, { "email.smtp_username" => "user", "email.smtp_password" => "secret" })
  end

  def call
    described_class.call(recipient: "operator@example.com", actor: users(:one))
  end

  it "sends one email directly and queues one" do
    expect { expect(call).to eq("sent") }.to change { ActionMailer::Base.deliveries.size }.by(1).and have_enqueued_job(ActionMailer::MailDeliveryJob)
    expect(described_class.latest_outcome).to eq("sent")
    expect(InstanceConfiguration::ServiceChecks.latest("email")).to be_passed
  end

  it "queues nothing when the direct one failed, and logs only the kind of error" do
    allow_any_instance_of(ActionMailer::MessageDelivery).to receive(:deliver_now).and_raise(Net::SMTPFatalError.new("550 user@smtp.example.com"))
    allow(Rails.logger).to receive(:warn)

    expect { expect(call).to eq("not_sent") }.not_to have_enqueued_job(ActionMailer::MailDeliveryJob)
    expect(described_class.latest_outcome).to eq("not_sent")
    expect(Rails.logger).to have_received(:warn).with("instance email test failed delivery=direct error=Net::SMTPFatalError")
  end

  it "says so when only the queue refused" do
    allow_any_instance_of(ActionMailer::MessageDelivery).to receive(:deliver_later).and_raise(RedisClient::CannotConnectError)

    expect(call).to eq("not_queued")
    expect(InstanceConfiguration::ServiceChecks.latest("email")).to be_failed
  end

  it "forgets the outcome when the settings change" do
    call
    save_settings(:email, { "email.smtp_username" => "other", "email.smtp_password" => "other-secret" })

    expect(described_class.latest_outcome).to be_nil
  end
end
