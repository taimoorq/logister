# frozen_string_literal: true

require "rails_helper"

RSpec.describe ProjectMemberRemovalSummary do
  let(:owner) { create(:user) }
  let(:member) { create(:user) }
  let(:project) { create(:project, user: owner) }
  let!(:membership) { create(:project_membership, project: project, user: member, role: :admin) }

  def assign(count, to:, status: :unresolved, in_project: project)
    create_list(:error_group, count, project: in_project, status: status, assignee: to, assigned_by: owner)
  end

  it "reports nothing assigned for someone who holds no issues" do
    assign(2, to: owner)

    expect(described_class.new(membership: membership)).to have_attributes(
      open_assigned_issues_count: 0,
      assigned_issues_count: 0,
      project: project,
      user: member,
      role: "admin",
      role_label: "Admin"
    )
  end

  it "counts the person's open issues in this project apart from closed ones" do
    assign(4, to: member)
    assign(2, to: member, status: :resolved)
    assign(1, to: member, status: :ignored)
    assign(3, to: owner)

    expect(described_class.new(membership: membership)).to have_attributes(
      open_assigned_issues_count: 4,
      assigned_issues_count: 7
    )
  end

  it "leaves out the person's issues in other projects" do
    other = create(:project, user: owner)
    create(:project_membership, project: other, user: member)
    assign(5, to: member, in_project: other)
    assign(1, to: member)

    expect(described_class.new(membership: membership).open_assigned_issues_count).to eq(1)
  end

  it "counts for everyone on the project at once with the same answers" do
    other = create(:project_membership, project: project, user: create(:user))
    assign(2, to: member)
    assign(1, to: member, status: :resolved)
    create(:api_key, project: project, user: member)
    create(:api_key, project: project, user: member, revoked_at: Time.current)

    summaries = described_class.for_project(project, [ membership, other ])

    expect(summaries.fetch(membership.id)).to have_attributes(open_assigned_issues_count: 2, closed_assigned_issues_count: 1, active_keys_count: 1)
    expect(summaries.fetch(other.id)).to have_attributes(assigned_issues_count: 0, active_keys_count: 0)
    expect(described_class.new(membership: membership)).to have_attributes(closed_assigned_issues_count: 1, active_keys_count: 1)
  end

  it "matches what removing the membership unassigns" do
    assign(3, to: member)
    assign(2, to: member, status: :archived)
    summary = described_class.new(membership: membership)
    expected = summary.assigned_issues_count

    expect { membership.destroy! }
      .to change { project.error_groups.where(assigned_user_id: nil).count }.by(expected)
    expect(project.error_groups.where(assigned_user_id: member.id)).to be_empty
  end

  it "uses one query however many issues are assigned" do
    viewer = create(:project_membership, project: project, user: create(:user))
    assign(1, to: viewer.user)
    assign(30, to: member)
    few = described_class.new(membership: viewer)
    many = described_class.new(membership: membership)
    membership.project
    membership.user
    viewer.project
    viewer.user

    few_queries = capture_sql { [ few.open_assigned_issues_count, few.assigned_issues_count ] }
    many_queries = capture_sql { [ many.open_assigned_issues_count, many.assigned_issues_count ] }

    expect(few_queries.size).to eq(1)
    expect(many_queries.size).to eq(1)
    expect(few.role_label).to eq("Member")
  end
end
