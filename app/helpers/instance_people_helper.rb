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
    summary.deletes_projects_first? ? owned_projects_deletion_facts(summary) : account_deletion_facts(summary)
  end

  # "38 issues and about 12,000 events and traces"
  def owned_data_words(summary)
    rows = summary.owned_events_and_traces
    "#{pluralize(number_with_delimiter(summary.owned_issues_count), 'issue')} and #{'about ' if rows.approximate?}#{number_with_delimiter(rows.count)} events and traces"
  end

  private

  def account_deletion_facts(summary)
    first_name = person_first_name(summary.user)
    shared = summary.shared_projects.map { |row| row.project.name }
    issues = summary.open_assigned_issues_count

    changes = []
    changes << "#{first_name} loses access to #{shared.to_sentence(last_word_connector: ' and ')}." if shared.any?
    changes << "Their #{pluralize(number_with_delimiter(issues), 'open issue')} #{issues == 1 ? 'goes' : 'go'} back to unassigned." if issues.positive?
    changes << handed_over_keys_words(summary) if summary.active_api_keys_in_shared_projects_count.positive?

    [
      [ :deleted, "#{first_name}’s sign-in, their notification choices and their command line sessions." ],
      ([ :changes, changes.join(" ") ] if changes.any?),
      [ :stays, account_deletion_stays(shared) ]
    ].compact
  end

  # A key goes on accepting events after the account is gone, also from someone
  # who kept a copy of it, so the owner is the one to replace it.
  def handed_over_keys_words(summary)
    count = summary.active_api_keys_in_shared_projects_count
    return "1 API key passes to its project’s owner and keeps working, so the owner may want to replace it." if count == 1

    "#{number_with_delimiter(count)} API keys pass to the owners of their projects and keep working, so the owners may want to replace them."
  end

  def account_deletion_stays(shared)
    return "Everything in projects other people own." if shared.empty?

    "#{shared.to_sentence(last_word_connector: ' and ')} and everything in #{shared.one? ? 'it' : 'them'}."
  end

  def owned_projects_deletion_facts(summary)
    names = summary.owned_projects.map { |row| row.project.name }
    [
      [ :deleted, "#{names.to_sentence(last_word_connector: ' and ')}, with #{owned_data_words(summary)}." ],
      [ :stops, "#{names.one? ? 'That project stops' : 'Those projects stop'} receiving data right away." ],
      [ :stays, "#{person_first_name(summary.user)}’s account, until #{names.one? ? 'the project is' : 'the projects are'} gone. Then come back here to delete it." ]
    ]
  end
end
