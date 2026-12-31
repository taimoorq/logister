# frozen_string_literal: true

# The numbers for the "Remove a person" dialog. Removing a membership runs
# ProjectMembership#clear_assigned_error_groups, which unassigns every issue
# the person holds in that project; this counts them first, in one query.
class ProjectMemberRemovalSummary
  attr_reader :membership

  delegate :project, :user, :role, to: :membership

  def initialize(membership:)
    @membership = membership
  end

  # Changes: open issues that go back to unassigned ("Their 4 open issues").
  def open_assigned_issues_count
    assigned_counts_by_status.fetch("unresolved", 0)
  end

  # Every issue the callback unassigns, including resolved, ignored and
  # archived ones that still carry the person's name.
  def assigned_issues_count
    assigned_counts_by_status.values.sum
  end

  def role_label
    ProjectMembership::ROLE_LABELS.fetch(role)
  end

  private

  def assigned_counts_by_status
    @assigned_counts_by_status ||= project.error_groups.where(assigned_user_id: user.id).group(:status).count
  end
end
