# frozen_string_literal: true

# One person's command line sessions as My account lists them: the ones still
# signed in, the ones that ended lately, and the projects each may reach. It
# never loads a token's digest.
class AccountCliSessions
  ACTIVE_LIMIT = 25
  ENDED_LIMIT = 10
  ENDED_WINDOW = 30.days
  SAFE_FIELDS = %i[
    uuid
    name
    scopes
    all_projects
    allowed_project_ids
    expires_at
    revoked_at
    last_used_at
    created_at
  ].freeze

  def initialize(user, now: Time.current)
    @user = user
    @now = now
  end

  def active
    @active ||= active_scope.select(*SAFE_FIELDS).readonly.order(created_at: :desc, uuid: :desc).limit(ACTIVE_LIMIT).to_a
  end

  # Every active session, also those past the end of the list.
  def active_count
    @active_count ||= active.size < ACTIVE_LIMIT ? active.size : active_scope.count
  end

  def active_truncated?
    active_count > ACTIVE_LIMIT
  end

  def ended
    @ended ||= ended_scope.select(*SAFE_FIELDS).readonly
                          .order(Arel.sql("COALESCE(cli_access_tokens.revoked_at, cli_access_tokens.expires_at) DESC"), uuid: :desc)
                          .limit(ENDED_LIMIT)
                          .to_a
  end

  def ended_count
    @ended_count ||= ended.size < ENDED_LIMIT ? ended.size : ended_scope.count
  end

  def ended_truncated?
    ended_count > ENDED_LIMIT
  end

  # Names of the chosen projects a session can still reach. Someone who has left
  # a project can no longer reach it through a session either.
  def project_names_for(session)
    project_names.values_at(*session.allowed_project_ids).compact.sort_by(&:downcase)
  end

  private

  attr_reader :user, :now

  def active_scope
    user.cli_access_tokens.where(revoked_at: nil).where("cli_access_tokens.expires_at > ?", now)
  end

  def ended_scope
    user.cli_access_tokens.where(
      <<~SQL.squish,
        cli_access_tokens.revoked_at >= :cutoff OR
          (cli_access_tokens.revoked_at IS NULL AND cli_access_tokens.expires_at BETWEEN :cutoff AND :now)
      SQL
      cutoff: now - ENDED_WINDOW,
      now: now
    )
  end

  def project_names
    @project_names ||= begin
      ids = active.reject(&:all_projects?).flat_map(&:allowed_project_ids).uniq
      ids.empty? ? {} : user.accessible_projects.where(id: ids).pluck(:id, :name).to_h
    end
  end
end
