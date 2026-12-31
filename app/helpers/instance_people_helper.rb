# frozen_string_literal: true

# Words about people on the instance's Users pages.
module InstancePeopleHelper
  # What still names a person, and what someone can do about it.
  REFERENCING_WORDS = {
    github_installations: "They connected a GitHub App installation, which stays linked to them.",
    github_links: "They linked a GitHub installation to a project they don’t own. Unlink it in that project’s settings and have someone else link it again.",
    symbol_files: "They uploaded symbol files to a project they don’t own. Delete those files in that project first.",
    mapping_files: "They uploaded mapping files to a project they don’t own. Delete those files in that project first.",
    issue_links: "They linked a GitHub issue in a project they don’t own. Remove that link from the issue first.",
    evidence_downloads: "They downloaded evidence from a project they don’t own. That record is kept, so the account has to stay.",
    installation_checks: "They ran the last check of a service in instance settings. Run that check again yourself first."
  }.freeze

  def person_first_name(user)
    user.name.to_s.split.first || user.email
  end

  def person_initials(user)
    words = user.name.to_s.split
    letters = words.size > 1 ? "#{words.first.first}#{words.last.first}" : (words.first || user.email).first(2)
    letters.upcase
  end

  def logister_admin?(user)
    return true if user.application_admin?

    ENV.fetch("LOGISTER_ADMIN_EMAILS", "").split(",").map { |email| email.strip.downcase }.include?(user.email.to_s.downcase)
  end

  # "Dana Kim · 17 projects · joined Feb 15, 2026"
  def person_summary(user, projects:)
    parts = [ user.name.presence, pluralize(number_with_delimiter(projects), "project") ].compact
    safe_join([ parts.join(" · "), " · joined ", local_time_tag(user.created_at, format: :date_only) ])
  end

  # Why an account can't be deleted, then what to do: two strings or more.
  def deletion_blocked_words(summary)
    first_name = person_first_name(summary.user)
    case summary.blocked_reason
    when :own_account
      [ "This is your own account.", "Another Logister admin can delete it." ]
    when :claimed_installation
      [ "#{first_name} set up this Logister, and it stays linked to their account.", "It can’t be handed to someone else yet, so the account has to stay." ]
    when :referenced_records
      [ "Other records still name #{first_name}.", *summary.referencing_record_kinds.map { |kind| REFERENCING_WORDS.fetch(kind) } ]
    end
  end

  # What pressing the dialog's button does right now, as its facts. A person who
  # owns projects loses those first; the account goes on a second visit.
  def deletion_facts(summary)
    summary.deletes_projects_first? ? project_deletion_facts(summary) : account_deletion_facts(summary)
  end

  # Keys the person made in other people's projects go with the account, and so
  # does everything those keys delivered.
  def deletion_keys_words(summary)
    count = summary.api_keys_in_shared_projects_count
    return if count.zero?

    "#{number_with_delimiter(count)} API #{'key'.pluralize(count)} they created in other people’s projects, and every event sent with #{count == 1 ? 'it' : 'them'}"
  end

  # "38 issues and about 12,000 events and traces"
  def owned_data_words(summary)
    rows = summary.owned_events_and_traces
    "#{pluralize(number_with_delimiter(summary.owned_issues_count), 'issue')} and #{'about ' if rows.approximate?}#{number_with_delimiter(rows.count)} events and traces"
  end

  private

  def account_deletion_facts(summary)
    first_name = person_first_name(summary.user)
    keys = deletion_keys_words(summary)
    shared = summary.shared_projects.map { |row| row.project.name }
    issues = summary.open_assigned_issues_count

    deleted = [ "#{first_name}’s sign-in, their notification choices and their command line sessions" ]
    deleted << keys if keys
    changes = []
    changes << "#{first_name} loses access to #{shared.to_sentence(last_word_connector: ' and ')}." if shared.any?
    changes << "Their #{pluralize(number_with_delimiter(issues), 'open issue')} #{issues == 1 ? 'goes' : 'go'} back to unassigned." if issues.positive?

    [
      [ :deleted, "#{deleted.join('. Also ')}." ],
      ([ :changes, changes.join(" ") ] if changes.any?),
      [ :stays, account_deletion_stays(shared, keys) ]
    ].compact
  end

  def account_deletion_stays(shared, keys)
    return "Everything in projects other people own." if shared.empty? && keys.nil?
    return "Those projects, and what other keys sent to them." if keys

    "#{shared.to_sentence(last_word_connector: ' and ')} and everything in #{shared.one? ? 'it' : 'them'}."
  end

  def project_deletion_facts(summary)
    names = summary.owned_projects.map { |row| row.project.name }
    [
      [ :deleted, "#{names.to_sentence(last_word_connector: ' and ')}, with #{owned_data_words(summary)}." ],
      [ :stops, "#{names.one? ? 'That project stops' : 'Those projects stop'} receiving data right away." ],
      [ :stays, "#{person_first_name(summary.user)}’s account, until #{names.one? ? 'the project is' : 'the projects are'} gone. Then come back here to delete it." ]
    ]
  end
end
