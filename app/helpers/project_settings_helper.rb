# frozen_string_literal: true

# Project settings pages: the frame every page shares, and the words that
# several of them say the same way.
module ProjectSettingsHelper
  # A whole settings page: the project's header, then the settings frame with
  # its navigation. key is a page of ProjectSettingsNavigation, or :overview.
  def project_settings_page(key, title:, lead: nil, badge: nil, action: nil, crumbs: nil, &block)
    render layout: "project_settings/page",
           locals: { key: key, title: title, lead: lead, badge: badge, action: action, crumbs: crumbs },
           &block
  end

  # The trail for a page below a settings page: API keys › Revoked keys.
  def project_settings_crumbs(key, title)
    page = settings_navigation.page(key)
    [ [ "Settings", settings_navigation.overview_path ], [ page.title, settings_navigation.path_for(key) ], [ title, nil ] ]
  end

  # The settings page, or the task under it, that an overview's next step opens.
  def settings_next_step_path(step)
    settings_navigation.path_for([ step.page, step.task ].compact.join("_"))
  end

  # One page on the overview, with its current value.
  def settings_overview_row(row)
    page = settings_navigation.page(row.key)
    options = { href: settings_navigation.path_for(row.key), icon: page.icon }

    if row.value.in?([ "Not connected", "Not available yet" ])
      tone = row.key == :source && row.value == "Not connected" ? :warning : :neutral
      settings_row(row.title, sub: row.detail, **options) { settings_pill(row.value, tone: tone) }
    else
      settings_row(row.title, value: row.full_value, **options)
    end
  end

  # Data for a form that leaves a page with typed fields on it: what is typed
  # is settled first (see draft_first_controller.js).
  def settings_draft_first_data(data = {})
    data.merge(controller: "draft-first", action: "submit->draft-first#check", draft_first_draft_outlet: "form[data-controller~='draft']")
  end

  # A button that copies text. what tells a screen reader what "Copy" copies.
  def settings_copy_button(text, what: nil, label: "Copy", css: "st-btn st-btn-sm st-btn-secondary")
    tag.span(data: { controller: "copy", copy_text_value: text }) do
      tag.button(type: "button", class: css, data: { action: "copy#copy" }) do
        safe_join([
          tag.span(label, data: { copy_target: "buttonLabel" }, aria: { live: "polite" }),
          (tag.span(" #{what}", class: "sr-only") if what)
        ].compact)
      end
    end
  end

  def settings_ago(time)
    "#{time_ago_in_words(time)} ago"
  end

  def settings_date(time)
    local_time_tag(time, format: :date_only)
  end

  # A BoundedRowCount in words: "242,351", or "about 610,000" when it is an estimate.
  def bounded_count_in_words(count)
    [ ("about" if count.approximate?), number_with_delimiter(count.to_i) ].compact.join(" ")
  end

  def counted(number, noun)
    "#{number_with_delimiter(number)} #{noun.pluralize(number)}"
  end

  # What a person is called in a sentence, and what their picture shows.
  def settings_initials(user)
    words = user.name.present? ? user.name.split : [ user.email ]
    words.first(2).map { |word| word[0] }.join.upcase
  end

  # --- People ----------------------------------------------------------------

  # "4 open and 2 closed issues", "1 open issue", or nil for none.
  def assigned_issues_words(summary)
    open = summary.open_assigned_issues_count
    closed = summary.closed_assigned_issues_count
    return if open.zero? && closed.zero?
    return counted(open, "open issue") if closed.zero?
    return counted(closed, "closed issue") if open.zero?

    "#{number_with_delimiter(open)} open and #{counted(closed, 'closed issue')}"
  end

  # What removing a person does, with their own numbers.
  def member_removal_facts(project, membership, summary)
    yourself = membership.user == current_user
    issues = assigned_issues_words(summary)
    kept = [ "#{yourself ? 'Your' : 'Their'} Logister account, #{yourself ? 'your' : 'their'} other projects and everything #{yourself ? 'you' : 'they'} wrote here." ]
    if summary.active_keys_count.positive?
      kept << "The #{counted(summary.active_keys_count, 'active API key')} #{yourself ? 'you' : 'they'} created #{summary.active_keys_count == 1 ? 'keeps' : 'keep'} working until someone revokes #{summary.active_keys_count == 1 ? 'it' : 'them'}."
    end

    {
      stops: "#{yourself ? 'You' : user_display_name(membership.user)} can no longer open #{project.name} or get its alerts.",
      changes: ("#{yourself ? 'Your' : 'Their'} #{issues} #{summary.assigned_issues_count == 1 ? 'goes' : 'go'} back to unassigned." if issues),
      stays: kept.join(" ")
    }.compact
  end

  # --- API keys --------------------------------------------------------------

  # What revoking a key does. mobile_tokens is how many short-lived mobile
  # tokens issued with it still work; others is how many other keys stay active.
  def key_revocation_facts(project, api_key, mobile_tokens:, others:)
    used = api_key.last_used_at ? "It was last used #{settings_ago(api_key.last_used_at)}." : "It has never been used."
    stops = "Anything that sends data with #{api_key.name} is refused at once. #{used}"
    stops += " The #{counted(mobile_tokens, 'mobile token')} issued with it #{mobile_tokens == 1 ? 'stops' : 'stop'} working too." if mobile_tokens.positive?

    stays = "Everything already received with it. "
    stays += if others.zero?
      "#{project.name} has no other active key, so it receives nothing until you create one."
    else
      "#{others == 1 ? 'The other active key keeps' : "The #{number_with_delimiter(others)} other active keys keep"} working."
    end

    { stops: stops, changes: "A revoked key can’t be turned on again. Create a new one instead.", stays: stays }
  end

  # The limit on accepted requests, as [words, where it comes from].
  def project_request_limit_words(project)
    requests = project.public_api_rate_limit_requests_effective(Project.default_public_api_rate_limit_requests)
    period = project.public_api_rate_limit_period_seconds_effective(Project.default_public_api_rate_limit_period_seconds)
    own = project.public_api_rate_limit_requests_override.present? || project.public_api_rate_limit_period_seconds_override.present?

    [
      "#{number_with_delimiter(requests)} requests #{rate_limit_period_words(period)} per key",
      own ? "Set for this project by an admin of this Logister" : "Set for the whole instance by an admin of this Logister"
    ]
  end

  def rate_limit_period_words(seconds)
    { 1 => "a second", 60 => "a minute", 3_600 => "an hour", 86_400 => "a day" }.fetch(seconds) do
      "every #{number_with_delimiter(seconds)} seconds"
    end
  end

  # --- Archive and delete ----------------------------------------------------

  # What archiving does. Its keys are revoked for good, and the nightly cleanup
  # keeps running, so both are said before anyone confirms.
  def project_archive_facts(project, summary)
    keys = summary.active_api_keys_count
    {
      stops: [
        "#{project.name} accepts no new data and sends no alerts.",
        ("#{keys == 1 ? 'Its API key is' : "All #{number_with_delimiter(keys)} API keys are"} revoked." if keys.positive?)
      ].compact.join(" "),
      changes: "It moves to Archived on the Projects list. You can restore it whenever you like, and then create a new API key.",
      stays: "Its #{counted(summary.issues_count, 'issue')}, its people and its settings. The nightly cleanup still removes data that is past the periods in Storage & retention."
    }
  end

  # The four lines of the Delete task, as [kind, label, sentence].
  def project_deletion_facts(project, summary)
    keys = summary.active_api_keys_count
    archives = summary.archives_count
    links = summary.links_count
    deleted = [
      counted(summary.issues_count, "issue"),
      "#{bounded_count_in_words(summary.events_and_traces)} events and traces",
      ("#{counted(archives, 'archive')} in storage" if archives.positive?),
      ("its #{counted(links, 'link')} to other projects" if links.positive?)
    ].compact
    others = summary.people_count - 1
    stops = if keys.zero?
      "No new data is accepted from the moment you confirm."
    else
      "#{keys == 1 ? 'Its API key stops' : "All #{number_with_delimiter(keys)} API keys stop"} working the moment you confirm, so no new data is accepted."
    end
    stops += " #{others == 1 ? 'The other person here loses' : "The #{number_with_delimiter(others)} other people here lose"} access to it." if others.positive?

    [
      [ :stops, "Stops now", stops ],
      [ :deleted, "Deleted", "#{deleted.to_sentence.upcase_first}." ],
      [ :stays, "Stays", "#{[ 'Everyone’s account', 'your other projects', *summary.github_accounts.map { |login| "the GitHub app on #{login}" } ].to_sentence}." ],
      [ :takes, "Takes", "Usually a few minutes in the background, longer for a lot of data. You can leave the page: the Projects list shows it under Archived as Deleting until it is gone." ]
    ]
  end
end
