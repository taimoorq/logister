# frozen_string_literal: true

require "rails_helper"

RSpec.describe SettingsNavigation, type: :model do
  def navigation(current: :overview, groups: nil)
    described_class.new(
      label: "Settings",
      aria_label: "Project settings",
      overview_path: "/settings",
      current: current,
      groups: groups || [
        described_class.group(
          "Project",
          described_class.item(:general, "General", "/settings/general", icon: :settings),
          described_class.item(:people, "People", "/settings/people")
        ),
        described_class.group("Only you", described_class.item(:notifications, "My notifications", "/settings/notifications"))
      ]
    )
  end

  it "lists the pages in the order the groups give them" do
    expect(navigation.items.map(&:key)).to eq(%i[general people notifications])
    expect(navigation.groups.map(&:label)).to eq([ "Project", "Only you" ])
  end

  it "opens on the overview, which has no trail" do
    overview = navigation

    expect(overview).to be_overview
    expect(overview.current_item).to eq(overview.overview)
    expect(overview.overview.path).to eq("/settings")
    expect(overview.crumbs).to eq([])
  end

  it "marks the open page and trails it from the area" do
    people = navigation(current: "people")

    expect(people).not_to be_overview
    expect(people.current_item.label).to eq("People")
    expect(people.items.select { |item| people.current?(item) }.map(&:key)).to eq([ :people ])
    expect(people.crumbs).to eq([ [ "Settings", "/settings" ], [ "People", nil ] ])
  end

  it "leaves out a group with no pages, so a heading never stands alone" do
    with_empty = navigation(groups: [
      described_class.group("Logister admins", nil),
      described_class.group("Project", described_class.item(:general, "General", "/settings/general"))
    ])

    expect(with_empty.groups.map(&:label)).to eq([ "Project" ])
  end

  it "trails only the area for a page it does not list" do
    expect(navigation(current: :billing).crumbs).to eq([ [ "Settings", "/settings" ] ])
  end

  it "names the landmark after the area unless told otherwise" do
    plain = described_class.new(label: "Instance settings", overview_path: "/admin", groups: [])

    expect(plain.aria_label).to eq("Instance settings")
    expect(navigation.aria_label).to eq("Project settings")
  end
end
