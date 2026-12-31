# frozen_string_literal: true

require "rails_helper"

RSpec.describe InstancePeopleHelper, type: :helper do
  it "falls back to the email address for someone without a name" do
    user = build(:user, name: nil, email: "sam@example.com")

    expect(helper.person_first_name(user)).to eq("sam@example.com")
    expect(helper.person_initials(user)).to eq("SA")
    expect(helper.person_initials(build(:user, name: "Dana van der Kim"))).to eq("DK")
  end

  it "knows an administrator named by the environment" do
    original = ENV["LOGISTER_ADMIN_EMAILS"]
    ENV["LOGISTER_ADMIN_EMAILS"] = "other@example.com, Sam@Example.com"

    expect(helper.logister_admin?(build(:user, email: "sam@example.com"))).to be(true)
    expect(helper.logister_admin?(build(:user, email: "dana@example.com"))).to be(false)
    expect(helper.logister_admin?(build(:user, application_admin: true))).to be(true)
  ensure
    ENV["LOGISTER_ADMIN_EMAILS"] = original
  end
end
