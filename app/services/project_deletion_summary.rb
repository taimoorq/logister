# frozen_string_literal: true

# The numbers for the "Delete project" task: what stops, what is deleted and
# what stays. Each reader runs one query the first time it is called.
#
# Events and traces are BoundedRowCount results (`count`, `exact?`,
# `approximate?`): exact up to 100,000 rows and PostgreSQL's planner estimate
# above that, so a project with millions of events costs the same to describe
# as a small one. The other counts are exact integers over small tables.
class ProjectDeletionSummary
  attr_reader :project

  def initialize(project:, count_limit: BoundedRowCount::DEFAULT_LIMIT)
    @project = project
    @count_limit = count_limit
  end

  # Stops now: keys that stop accepting data the moment deletion is confirmed.
  def active_api_keys_count
    @active_api_keys_count ||= project.api_keys.active.count
  end

  # Deleted: every issue, whatever its status.
  def issues_count
    @issues_count ||= project.error_groups.count
  end

  # Deleted: every stored event, including error events.
  def events
    @events ||= bounded(project.ingest_events)
  end

  # Deleted: every stored trace span.
  def traces
    @traces ||= bounded(project.trace_spans)
  end

  def events_and_traces
    events + traces
  end

  # Deleted: finished exports held in archive storage. Dry runs wrote nothing.
  def archives_count
    @archives_count ||= project.telemetry_archives.completed.where(dry_run: false).count
  end

  # Deleted: links to other projects, in either direction.
  def links_count
    @links_count ||= ProjectLink.touching(project).count
  end

  # Stops: the owner and every member lose the project.
  def people_count
    @people_count ||= 1 + project.project_memberships.count
  end

  # Stays: GitHub accounts whose app installation outlives the project.
  def github_accounts
    @github_accounts ||= project.github_installations.order(:account_login).pluck(:account_login).uniq
  end

  # What the owner types to unlock the button.
  def confirmation_phrase
    project.slug
  end

  def confirmed_by?(typed)
    typed.to_s.strip == confirmation_phrase
  end

  # False once the project is archived, when "Archive instead" has nothing to offer.
  def archivable?
    !project.archived?
  end

  def deletion_requested?
    project.purge_pending?
  end

  private

  def bounded(relation)
    BoundedRowCount.call(relation, limit: @count_limit)
  end
end
