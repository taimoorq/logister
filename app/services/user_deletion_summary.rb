# frozen_string_literal: true

# The numbers and rules for the "Delete a person" dialog on a user's admin
# page, matching what Admin::UsersController#destroy does today: projects the
# person owns are deleted first, and the account goes afterwards unless one of
# the blocking rules applies.
#
# Query count is fixed whatever the person owns. Events and traces across the
# projects they own are BoundedRowCount results (exact up to 100,000 rows,
# PostgreSQL's planner estimate above that); the other counts are exact.
class UserDeletionSummary
  OwnedProject = Data.define(:project, :issues_count)

  SharedProject = Data.define(:project, :role) do
    def role_label
      ProjectMembership::ROLE_LABELS.fetch(role)
    end
  end

  # Records that name the person through a foreign key with no cascade, so the
  # account cannot be deleted while one exists. Rows inside projects the
  # person owns are left out: those go when the projects are deleted first.
  REFERENCING_RECORDS = {
    github_installations: ->(user, _owned) { GithubInstallation.where(installed_by_id: user.id) },
    github_links: ->(user, owned) { ProjectGithubInstallation.where(linked_by_id: user.id).where.not(project_id: owned) },
    symbol_files: ->(user, owned) { AppleSymbolArtifact.where(uploaded_by_id: user.id).where.not(project_id: owned) },
    mapping_files: ->(user, owned) { AndroidMappingFile.where(uploaded_by_id: user.id).where.not(project_id: owned) },
    issue_links: ->(user, owned) { ErrorGroupExternalLink.where(created_by_id: user.id).where.not(project_id: owned) },
    evidence_downloads: ->(user, owned) { EvidenceAccessAudit.where(user_id: user.id).where.not(project_id: owned) },
    installation_checks: ->(user, _owned) { InstallationStep.where(last_verified_by_user_id: user.id) }
  }.freeze

  attr_reader :user, :acting_user

  def initialize(user:, acting_user: nil, count_limit: BoundedRowCount::DEFAULT_LIMIT)
    @user = user
    @acting_user = acting_user
    @count_limit = count_limit
  end

  # Projects the person owns, by name, each with its issue count. These are
  # deleted, with their data, before the account can be.
  def owned_projects
    @owned_projects ||= begin
      projects = user.projects.order(:name, :id).to_a
      issues = ErrorGroup.where(project_id: projects.map(&:id)).group(:project_id).count
      projects.map { |project| OwnedProject.new(project: project, issues_count: issues.fetch(project.id, 0)) }
    end
  end

  def owned_projects_count
    owned_projects.size
  end

  def owned_issues_count
    owned_projects.sum(&:issues_count)
  end

  # Every stored event in the projects the person owns, as one bounded count.
  def owned_events
    @owned_events ||= owned_rows(IngestEvent)
  end

  # Every stored trace span in the projects the person owns.
  def owned_traces
    @owned_traces ||= owned_rows(TraceSpan)
  end

  def owned_events_and_traces
    owned_events + owned_traces
  end

  # Projects other people own that the person can open, by name, with the role.
  def shared_projects
    @shared_projects ||= user.project_memberships.includes(:project).map do |membership|
      SharedProject.new(project: membership.project, role: membership.role)
    end.sort_by { |shared| [ shared.project.name.to_s.downcase, shared.project.id ] }
  end

  # Changes: open issues in other people's projects that go back to
  # unassigned. Issues in projects the person owns are deleted with them.
  def open_assigned_issues_count
    @open_assigned_issues_count ||= ErrorGroup.unresolved
                                              .where(assigned_user_id: user.id)
                                              .where.not(project_id: owned_project_ids)
                                              .count
  end

  # Deleted: command line sessions that still work (not revoked, not expired).
  def cli_sessions_count
    @cli_sessions_count ||= user.cli_access_tokens.active.count
  end

  # API keys the person holds, in any project. An owner's can include keys
  # handed to them when someone else's account was deleted.
  def api_keys_count
    api_key_counts.fetch(:all)
  end

  # API keys the person holds in projects someone else owns, revoked ones
  # included. Deleting the account hands each key to its project's owner
  # (ApiKey.hand_over_to_project_owners), so no key and no event is lost.
  def api_keys_in_shared_projects_count
    api_key_counts.fetch(:shared)
  end

  # Changes: the ones among them that still accept events, and go on doing so
  # under the project's owner.
  def active_api_keys_in_shared_projects_count
    api_key_counts.fetch(:active_shared)
  end

  # True when confirming deletes the owned projects and leaves the account for
  # a second visit, once those deletions finish.
  def deletes_projects_first?
    owned_projects.any?
  end

  # Why the account cannot be deleted at all right now, in the order the
  # controller checks: :own_account, :claimed_installation or
  # :referenced_records. Nil when nothing blocks it.
  def blocked_reason
    return @blocked_reason if defined?(@blocked_reason)

    @blocked_reason = if own_account?
      :own_account
    elsif claimed_installation?
      :claimed_installation
    elsif referencing_record_kinds.any?
      :referenced_records
    end
  end

  def deletable?
    blocked_reason.nil?
  end

  def own_account?
    acting_user.present? && acting_user.id == user.id
  end

  # The person claimed this installation during first-run setup.
  def claimed_installation?
    return @claimed_installation if defined?(@claimed_installation)

    @claimed_installation = Installation.where(claimed_by_user_id: user.id).exists?
  end

  # Which kinds of record still name the person: keys of REFERENCING_RECORDS.
  def referencing_record_kinds
    @referencing_record_kinds ||= REFERENCING_RECORDS.filter_map do |kind, scope|
      kind if scope.call(user, owned_project_ids).exists?
    end
  end

  # What the admin types when projects are deleted too ("delete 2 projects").
  # Nil when the person owns none and no typing is asked for.
  def confirmation_phrase
    return unless deletes_projects_first?

    "delete #{owned_projects_count} #{'project'.pluralize(owned_projects_count)}"
  end

  def confirmed_by?(typed)
    confirmation_phrase.nil? || typed.to_s.strip.downcase == confirmation_phrase
  end

  private

  def owned_project_ids
    owned_projects.map { |owned| owned.project.id }
  end

  def owned_rows(model)
    return BoundedRowCount.exact(0) if owned_project_ids.empty?

    BoundedRowCount.call(model.where(project_id: owned_project_ids), limit: @count_limit)
  end

  def api_key_counts
    @api_key_counts ||= begin
      shared = user.api_keys.where.not(project_id: owned_project_ids)
      { all: user.api_keys.count, shared: shared.count, active_shared: shared.active.count }
    end
  end
end
