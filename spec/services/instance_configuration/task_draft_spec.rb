# frozen_string_literal: true

require "rails_helper"

RSpec.describe InstanceConfiguration::TaskDraft, type: :model do
  include_context "clean instance environment"

  subject(:draft) { described_class.new(task: :email, user: users(:one)) }

  def reread
    described_class.new(task: :email, user: users(:one)).values
  end

  it "keeps typed values as ciphertext between steps" do
    draft.store!("email.smtp_username" => "mailer", "email.smtp_password" => "typed-password")

    expect(reread).to eq("email.smtp_username" => "mailer", "email.smtp_password" => "typed-password")
    expect(InstanceSettingDraft.pluck(:encrypted_value).join).not_to include("mailer", "typed-password")
    expect(InstanceSettingDraft.first.inspect).not_to include(InstanceSettingDraft.first.encrypted_value)
  end

  it "replaces a value typed again and ignores a secret left empty" do
    draft.store!("email.smtp_username" => "first", "email.smtp_password" => "typed-password")
    draft.store!("email.smtp_username" => "second", "email.smtp_password" => "")

    expect(reread).to eq("email.smtp_username" => "second", "email.smtp_password" => "typed-password")
  end

  it "keeps an emptied field, and drops one that is back to the saved value" do
    save_settings(:email, { "email.smtp_username" => "saved" })
    draft.store!("email.smtp_username" => "")
    expect(reread).to eq("email.smtp_username" => "")

    draft.store!("email.smtp_username" => "saved")
    expect(reread).to be_empty
  end

  it "belongs to one person and one task, and is forgotten when discarded" do
    draft.store!("email.smtp_username" => "mailer")

    expect(described_class.new(task: :email, user: users(:two)).values).to be_empty
    expect(described_class.new(task: :github, user: users(:one)).values).to be_empty
    draft.discard!
    expect(draft).to be_empty
    expect(InstanceSettingDraft.count).to eq(0)
  end

  it "is not used after its lifetime and cleaned up by the next discard" do
    draft.store!("email.smtp_password" => "typed-password")
    travel described_class::LIFETIME + 1.minute do
      expect(reread).to be_empty
      described_class.new(task: :github, user: users(:two)).discard!
      expect(InstanceSettingDraft.count).to eq(0)
    end
  end

  it "skips a value that can't be read anymore" do
    draft.store!("email.smtp_username" => "mailer")
    InstanceSettingDraft.update_all(encrypted_value: "unreadable")

    expect(reread).to be_empty
  end

  it "goes with the person's account" do
    person = create(:user)
    described_class.new(task: :email, user: person).store!("email.smtp_username" => "mailer")

    expect { person.destroy! }.to change(InstanceSettingDraft, :count).by(-1)
  end
end
