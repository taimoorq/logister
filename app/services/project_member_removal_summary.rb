# frozen_string_literal: true

# The numbers for the "Remove a person" dialog. Removing a membership runs
# ProjectMembership#clear_assigned_error_groups, which unassigns every issue
# the person holds in that project; this counts them first, in one query. A
# page that lists everyone uses for_project, which counts for all of them at
# once.
class ProjectMemberRemovalSummary
  attr_reader :membership

  delegate :project, :user, :role, to: :membership

  # { membership id => summary }, for memberships of one project.
  def self.for_project(project, memberships)
    user_ids = memberships.map(&:user_id)
    issues = Hash.new { |counts, user_id| counts[user_id] = {} }
    project.error_groups.where(assigned_user_id: user_ids).group(:assigned_user_id, :status).count
           .each { |(user_id, status), count| issues[user_id][status] = count }
    keys = project.api_keys.active.where(user_id: user_ids).group(:user_id).count

    memberships.to_h do |membership|
      [ membership.id, new(membership: membership, assigned_counts: issues[membership.user_id], active_keys_count: keys.fetch(membership.user_id, 0)) ]
    end
  end

  def initialize(membership:, assigned_counts: nil, active_keys_count: nil)
    @membership = membership
    @assigned_counts_by_status = assigned_counts
    @active_keys_count = active_keys_count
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

  # Changes too: issues nobody has to look at any more, but whose name goes.
  def closed_assigned_issues_count
    assigned_issues_count - open_assigned_issues_count
  end

  # Stays: API keys the person created belong to the project and keep working.
  def active_keys_count
    @active_keys_count ||= project.api_keys.active.where(user_id: user.id).count
  end

  def role_label
    ProjectMembership::ROLE_LABELS.fetch(role)
  end

  private

  def assigned_counts_by_status
    @assigned_counts_by_status ||= project.error_groups.where(assigned_user_id: user.id).group(:status).count
  end
end
