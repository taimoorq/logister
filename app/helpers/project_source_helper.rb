# frozen_string_literal: true

# The words of the Source code page and the Connect GitHub task.
module ProjectSourceHelper
  # GitHub's permission names, as what Logister can do with them.
  GITHUB_PERMISSIONS = {
    "contents" => [ "Code", "Source files, for the lines in a stack trace, and CODEOWNERS" ],
    "metadata" => [ "Repository details", "Names, default branches and when code last changed" ],
    "issues" => [ "Issues", "For opening a GitHub issue from one here" ],
    "deployments" => [ "Deployments", "Which commit runs where" ],
    "pull_requests" => [ "Pull requests", nil ]
  }.freeze

  def source_connection_sentence(connection)
    names = connection.ready_repositories.map(&:full_name)
    synced = "Repositories were last synced #{settings_ago(connection.last_synced_at)}." if connection.last_synced_at

    case connection.state
    when :connected
      [ "Stack frames open in #{names.one? ? names.first : "#{names.size} repositories"} on GitHub.", synced ].compact.join(" ")
    when :blocked
      if names.any?
        "Stack frames open in #{names.one? ? names.first : "#{names.size} repositories"} on GitHub, but Logister can’t read every repository below."
      else
        "Logister can’t read the code of #{connection.project.name} on GitHub, so stack frames don’t open there."
      end
    when :off then "Every repository is turned off here, so stack frames don’t open on GitHub."
    else "Connecting GitHub lets stack frames open the exact line of code."
    end
  end

  def source_connection_pill(connection)
    label, tone = {
      connected: [ "Connected", :success ],
      blocked: [ "Needs a look", :warning ],
      off: [ "Off", :neutral ],
      unavailable: [ "Not available yet", :neutral ]
    }.fetch(connection.state, [ "Not connected", :neutral ])
    settings_pill(label, tone: tone)
  end

  # "Branch main · code in packages/api · runs from /app"
  def source_repository_words(repository)
    [
      repository.default_branch.present? ? "Branch #{repository.default_branch}" : "Default branch",
      repository.source_root.present? ? "code in #{repository.source_root}" : "code at the repository root",
      ("runs from #{repository.runtime_root}" if repository.runtime_root.present?)
    ].compact.join(" · ")
  end

  def source_repository_pill(repository)
    return if repository.ready?

    repository.no_access? ? settings_pill("Can’t be read", tone: :warning) : settings_pill("Off")
  end

  # "Ruby · updated 2 hours ago", from what GitHub last said about it.
  def github_repository_words(repository)
    changed = begin
      Time.zone.parse(repository.metadata["pushed_at"].to_s)
    rescue ArgumentError
      nil
    end
    [
      repository.metadata["language"].presence,
      changed ? "updated #{settings_ago(changed)}" : ("branch #{repository.default_branch}" if repository.default_branch.present?)
    ].compact.join(" · ").upcase_first.presence
  end

  def github_account_words(account, person_label: "Connected by")
    person = account.linked? ? account.link.linked_by : account.installation.installed_by
    [
      ("#{person_label} #{person.email}" if person),
      "#{counted(account.visible_count, 'repository')} visible"
    ].compact.join(" · ")
  end

  # What was connected, then what happens next.
  def source_connected_words(repositories)
    names = repositories.map(&:repo_name)
    title = names.size <= 2 ? "#{names.to_sentence} #{names.one? ? 'is' : 'are'} connected" : "#{names.size} repositories are connected"
    branches = repositories.filter_map(&:default_branch).uniq
    line = branches.one? ? "the exact line on #{branches.first}" : "the exact line"
    [ title, "Stack frames now link to #{line}, or to the commit an event names. That includes issues you already have." ]
  end

  # "Read-only", or what more GitHub allows, for an account's permissions.
  def github_access_summary(accounts)
    permissions = accounts.map(&:permissions)
    return "Not known yet" if permissions.all?(&:empty?)

    writes = permissions.flat_map { |granted| granted.select { |_name, level| level.in?(%w[write admin]) }.keys }.uniq
    return "Code and metadata, read-only" if writes.empty?

    writes == [ "issues" ] ? "Code read-only · can open issues" : "Read, and some changes"
  end

  def github_permission_rows(permissions)
    permissions.sort_by { |name, _level| [ GITHUB_PERMISSIONS.keys.index(name) || 99, name ] }.map do |name, level|
      title, detail = GITHUB_PERMISSIONS.fetch(name, [ name.humanize, nil ])
      [ title, detail, { "read" => "Read-only", "write" => "Read and change", "admin" => "Full access" }.fetch(level.to_s, level.to_s.humanize) ]
    end
  end

  # What disconnecting an account does to this project.
  def github_disconnect_facts(project, account)
    names = account.repositories.map(&:full_name)
    listed = names.size > 3 ? "#{names.first(2).join(', ')} and #{names.size - 2} more repositories" : names.to_sentence
    {
      stops: names.any? ? "Stack frames in #{project.name} stop opening in #{listed}." : "#{project.name} can no longer connect repositories from #{account.account_login}.",
      changes: ("#{names.one? ? 'That repository leaves' : 'Those repositories leave'} this project, with #{names.one? ? 'its' : 'their'} branch and paths." if names.any?),
      stays: "Everything on GitHub, the Logister app on #{account.account_login}, and every issue and event here."
    }.compact
  end

  def source_repository_removal_facts(project, repository, deployments:)
    {
      stops: "Stack frames in #{project.name} stop opening in #{repository.full_name}#{', and issues here can no longer be opened there' if repository.github_issue_creation_available?}.",
      deleted: "Its branch, runtime prefix and source root in this project.",
      stays: "The repository on GitHub#{", and the #{counted(deployments, 'deployment')} recorded here" if deployments.positive?}."
    }
  end
end
