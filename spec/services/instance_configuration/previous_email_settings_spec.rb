# frozen_string_literal: true

require "rails_helper"

RSpec.describe InstanceConfiguration::PreviousEmailSettings, type: :model do
  include_context "clean instance environment"

  let(:admin) { users(:one) }

  before { allow(InstanceConfiguration::Runtime).to receive(:apply!) }

  def save(section, values)
    InstanceConfiguration.save_section!(section, values: values, clear_keys: [], actor: admin)
  end

  def value(key)
    InstanceConfiguration.value(key)
  end

  def kept
    InstanceSettingPreviousValue.where(scope: "email").index_by(&:key)
  end

  def restore
    described_class.restore!(actor: admin, request_id: "request-restore")
  end

  describe "keeping what was saved before" do
    it "keeps nothing until a save changes an email setting" do
      expect(described_class).not_to be_available

      save("background_jobs", "background_jobs.sidekiq_concurrency" => "10")
      save("general", "general.public_url" => "https://errors.example.com")

      expect(described_class).not_to be_available
    end

    it "keeps the values saved before the save, secrets as ciphertext" do
      save("email", "email.smtp_address" => "smtp.old.example.com", "email.smtp_password" => "old-password")
      save("email", "email.smtp_address" => "smtp.new.example.com", "email.smtp_password" => "new-password")

      expect(described_class).to be_available
      expect(kept.keys).to match_array(described_class.setting_keys)
      expect(kept.fetch("email.smtp_password")).to have_attributes(saved_by_user: admin)
      expect(InstanceConfiguration::Cipher.unseal(kept.fetch("email.smtp_password").encrypted_value)).to eq("old-password")
      expect(InstanceConfiguration::Cipher.unseal(kept.fetch("email.smtp_address").encrypted_value)).to eq("smtp.old.example.com")
      expect(kept.fetch("email.smtp_port").encrypted_value).to be_nil
      expect(InstanceSettingPreviousValue.pluck(:encrypted_value).join).not_to include("old-password", "smtp.old.example.com")
    end

    it "keeps one step back only" do
      save("email", "email.smtp_address" => "smtp.first.example.com")
      save("email", "email.smtp_address" => "smtp.second.example.com")
      save("email", "email.smtp_address" => "smtp.third.example.com")

      expect(restore).to be_restored
      expect(value("email.smtp_address")).to eq("smtp.second.example.com")
    end

    it "is not replaced by a save that changes no email setting" do
      save("email", "email.smtp_address" => "smtp.old.example.com")
      save("email", "email.smtp_address" => "smtp.new.example.com")

      save("email", "email.smtp_address" => "smtp.new.example.com")
      save("general", "general.public_url" => "https://errors.example.com")

      expect(restore).to be_restored
      expect(value("email.smtp_address")).to eq("smtp.old.example.com")
    end

    it "treats the sender address as an email setting" do
      save("general", "general.email_from" => "old@example.com")
      save("general", "general.email_from" => "new@example.com", "general.public_url" => "https://errors.example.com")

      expect(restore).to have_attributes(restored?: true, keys: [ "general.email_from" ])
      expect(value("general.email_from")).to eq("old@example.com")
      expect(value("general.public_url")).to eq("https://errors.example.com")
    end

    it "counts a save of the whole Email page as one save" do
      save("email", "email.smtp_address" => "smtp.old.example.com")
      save("general", "general.email_from" => "old@example.com")

      InstanceConfiguration.save_page!(
        :email,
        values: { "email.smtp_address" => "smtp.new.example.com", "general.email_from" => "new@example.com", "general.public_url" => "https://ignored.example.com" },
        actor: admin
      )

      expect(value("email.smtp_address")).to eq("smtp.new.example.com")
      expect(value("general.email_from")).to eq("new@example.com")
      expect(InstanceSetting.find_by(key: "general.public_url")).to be_nil

      expect(restore.keys).to match_array(%w[email.smtp_address general.email_from])
      expect(value("email.smtp_address")).to eq("smtp.old.example.com")
      expect(value("general.email_from")).to eq("old@example.com")
    end

    it "keeps what it had when a save fails" do
      save("email", "email.smtp_address" => "smtp.first.example.com")
      save("email", "email.smtp_address" => "smtp.second.example.com")
      allow(InstanceConfiguration).to receive(:audit!).and_raise(ActiveRecord::StaleObjectError)

      expect { save("email", "email.smtp_address" => "smtp.third.example.com") }.to raise_error(ActiveRecord::StaleObjectError)

      expect(value("email.smtp_address")).to eq("smtp.second.example.com")
      expect(InstanceConfiguration::Cipher.unseal(kept.fetch("email.smtp_address").encrypted_value)).to eq("smtp.first.example.com")
    end

    it "keeps the fact that nothing was saved, so a first save can be undone" do
      save("email", "email.smtp_address" => "smtp.first.example.com", "email.smtp_password" => "first-password")

      expect(kept.values.map(&:encrypted_value).uniq).to eq([ nil ])
      expect(restore.keys).to eq(%w[email.smtp_address email.smtp_password])
      expect(InstanceSetting.where(key: described_class.setting_keys)).to be_empty
    end
  end

  describe "putting the previous settings back" do
    before do
      save("email", "email.smtp_address" => "smtp.old.example.com", "email.smtp_username" => "old-user", "email.smtp_password" => "old-password")
      save("email", "email.smtp_address" => "smtp.new.example.com", "email.smtp_password" => "new-password", "email.smtp_port" => "2525")
    end

    it "restores every setting the save changed, removing a value that was not saved before" do
      result = restore

      expect(result).to have_attributes(
        restored?: true,
        refused?: false,
        reason: nil,
        message: "The previous email settings are back in use.",
        keys: %w[email.smtp_address email.smtp_password email.smtp_port]
      )
      expect(value("email.smtp_address")).to eq("smtp.old.example.com")
      expect(value("email.smtp_password")).to eq("old-password")
      expect(value("email.smtp_username")).to eq("old-user")
      expect(InstanceSetting.find_by(key: "email.smtp_port")).to be_nil
      expect(value("email.smtp_port")).to eq(587)
      expect(InstanceSetting.find_by!(key: "email.smtp_password").updated_by_user).to eq(admin)
    end

    it "applies the restored settings to this process" do
      restore

      expect(InstanceConfiguration::Runtime).to have_received(:apply!).once
    end

    it "records each restored setting in the change history without its value" do
      expect { restore }.to change { InstanceSettingChange.where(action: "restored").count }.by(3)

      changes = InstanceSettingChange.where(action: "restored")
      expect(changes.map(&:key)).to match_array(%w[email.smtp_address email.smtp_password email.smtp_port])
      expect(changes.map(&:actor).uniq).to eq([ admin ])
      expect(changes.map(&:request_id).uniq).to eq([ "request-restore" ])
      expect(changes.find_by!(key: "email.smtp_password").details).to eq("section" => "email", "secret" => true, "restart_required" => false)
      expect(changes.map(&:details).to_json).not_to include("old-password", "new-password", "smtp.old.example.com", "smtp.new.example.com")
    end

    it "can be done once" do
      expect(restore).to be_restored

      expect(restore).to have_attributes(
        restored?: false,
        refused?: true,
        reason: :nothing_to_restore,
        message: "There are no previous email settings to put back.",
        keys: []
      )
      expect(described_class).not_to be_available
    end
  end

  it "makes the last check of the previous settings count again" do
    save("email", "email.smtp_address" => "smtp.old.example.com")
    InstanceConfiguration::ServiceChecks.record!(
      "email",
      result: InstanceConfiguration::Diagnostics::Result.new(success: true, summary: "Checked.", details: {}),
      fingerprint: InstanceConfiguration.fingerprint("email"),
      actor: admin
    )
    save("email", "email.smtp_address" => "smtp.new.example.com")

    expect { restore }.to change { InstanceConfiguration::ServiceChecks.latest("email").current? }.from(false).to(true)
  end

  describe "refusing" do
    it "refuses when no previous settings are kept" do
      expect(restore).to have_attributes(restored?: false, reason: :nothing_to_restore, message: "There are no previous email settings to put back.")
      expect(InstanceConfiguration::Runtime).not_to have_received(:apply!)
      expect(InstanceSettingChange.where(action: "restored")).to be_empty
    end

    it "refuses when the settings already match the kept ones" do
      save("email", "email.smtp_address" => "smtp.old.example.com")
      save("email", "email.smtp_address" => "smtp.new.example.com")
      InstanceSetting.find_by!(key: "email.smtp_address").update!(value: "smtp.old.example.com")

      expect(restore).to have_attributes(
        restored?: false,
        reason: :nothing_to_restore,
        message: "Email settings already match the ones in use before the last save."
      )
    end

    it "refuses, changing nothing, when the environment now controls a setting it would put back" do
      save("email", "email.smtp_address" => "smtp.old.example.com", "email.smtp_password" => "old-password")
      save("email", "email.smtp_address" => "smtp.new.example.com", "email.smtp_password" => "new-password")
      ENV["SES_SMTP_PASSWORD"] = "environment-password"

      result = restore

      expect(result).to have_attributes(restored?: false, reason: :environment_controlled, keys: [ "email.smtp_password" ])
      expect(result.message).to eq(
        "Nothing was put back. Your deploy's environment now sets SMTP password (SES_SMTP_PASSWORD), so Logister can't change it. " \
        "Change it in the environment, or remove the variable and try again."
      )
      expect(result.message).not_to include("environment-password", "old-password")
      expect(InstanceSetting.find_by!(key: "email.smtp_address").value).to eq("smtp.new.example.com")
      expect(InstanceSetting.find_by!(key: "email.smtp_password").value).to eq("new-password")
      expect(InstanceSettingChange.where(action: "restored")).to be_empty
      expect(InstanceConfiguration::Runtime).not_to have_received(:apply!)

      ENV.delete("SES_SMTP_PASSWORD")
      expect(restore).to be_restored
      expect(value("email.smtp_password")).to eq("old-password")
    end

    it "names every setting the environment controls" do
      save("email", "email.smtp_address" => "smtp.old.example.com", "email.smtp_password" => "old-password")
      save("email", "email.smtp_address" => "smtp.new.example.com", "email.smtp_password" => "new-password")
      ENV["SES_SMTP_ADDRESS"] = "smtp.environment.example.com"
      ENV["SES_SMTP_PASSWORD"] = "environment-password"

      expect(restore.message).to include(
        "now sets SMTP server (SES_SMTP_ADDRESS) and SMTP password (SES_SMTP_PASSWORD), so Logister can't change them.",
        "remove the variables and try again."
      )
    end
  end

  describe "a setting the environment controlled when the save was made" do
    before do
      save("email", "email.smtp_address" => "smtp.fallback.example.com", "email.smtp_username" => "old-user")
      ENV["SES_SMTP_ADDRESS"] = "smtp.environment.example.com"
    end

    it "is never kept, so the environment's value is not stored" do
      save("email", "email.smtp_address" => "smtp.other-fallback.example.com", "email.smtp_username" => "new-user")

      expect(kept.keys).to include("email.smtp_username")
      expect(kept.keys).not_to include("email.smtp_address")
    end

    it "is left alone by a restore and does not stop it" do
      save("email", "email.smtp_address" => "smtp.other-fallback.example.com", "email.smtp_username" => "new-user")

      expect(restore).to have_attributes(restored?: true, keys: [ "email.smtp_username" ])
      expect(value("email.smtp_username")).to eq("old-user")
      expect(InstanceSetting.find_by!(key: "email.smtp_address").value).to eq("smtp.other-fallback.example.com")
    end

    it "does not count a change to its saved fallback as a change to email settings" do
      expect { save("email", "email.smtp_address" => "smtp.other-fallback.example.com") }
        .not_to change { InstanceSettingPreviousValue.order(:id).pluck(:id) }
    end
  end

  it "treats a saved value that can no longer be read as not saved" do
    save("email", "email.smtp_address" => "smtp.old.example.com")
    InstanceSetting.find_by!(key: "email.smtp_address").update_columns(encrypted_value: "unreadable")

    expect { save("email", "email.smtp_address" => "smtp.new.example.com") }.not_to raise_error
    expect(kept.fetch("email.smtp_address").encrypted_value).to be_nil

    expect(restore).to be_restored
    expect(InstanceSetting.find_by(key: "email.smtp_address")).to be_nil
  end
end
