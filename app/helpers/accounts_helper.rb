# frozen_string_literal: true

# Wording for My account and its Change password task.
module AccountsHelper
  READABLE_THINGS = {
    "projects:read" => "projects",
    "project_summary:read" => "project summaries",
    "events:read" => "events",
    "errors:read" => "issues",
    "ai_context:read" => "AI context",
    "traces:read" => "traces",
    "monitors:read" => "monitors",
    "deployments:read" => "deployments",
    "insights:read" => "insights",
    "metrics:read" => "metrics"
  }.freeze

  WRITE_ABILITIES = {
    "artifacts:write" => "uploads mapping and symbol files",
    "errors:write" => "changes issues"
  }.freeze

  FIELD_ERRORS = {
    name: {
      too_long: "Use at most %{count} characters."
    },
    email: {
      blank: "Type an email address.",
      invalid: "That isn’t a complete email address, like name@example.com.",
      taken: "Another account already uses that address. Type a different one."
    },
    current_password: {
      blank: "Type your current password.",
      invalid: "That isn’t your current password."
    },
    password: {
      blank: "Type a new password.",
      too_short: "Use at least %{count} characters.",
      too_long: "Use at most %{count} characters."
    },
    password_confirmation: {
      confirmation: "This doesn’t match the new password. Type both again."
    }
  }.freeze

  def account_lead(user, session_count)
    sessions = if session_count.zero?
      "No command line session is signed in."
    else
      "#{pluralize(session_count, 'command line session')} #{session_count == 1 ? 'is' : 'are'} signed in."
    end

    "You sign in as #{user.email}. #{sessions}"
  end

  # One sentence for each refused field, in the order given. The first also says
  # that the whole save was refused (outcome), so it is said once.
  def account_field_errors(user, fields, outcome:)
    refused = fields.filter_map do |field|
      error = user.errors.where(field).first
      [ field, account_field_error(error) ] if error
    end

    refused.each_with_index.to_h { |(field, message), index| [ field, index.zero? ? "#{message} #{outcome}" : message ] }
  end

  # Attributes that mark a refused field and tie it to its message. help is the
  # id of the field's help line, if it has one.
  def account_field_aria(field, errors, help: nil)
    refused = errors.key?(field)
    { invalid: (true if refused), describedby: [ (account_field_error_id(field) if refused), help ].compact.join(" ").presence }
  end

  def account_field_error_tag(field, errors)
    settings_field_error(account_field_error_id(field), errors[field], focus: errors.keys.first == field)
  end

  # Where a session may go, when it was last used and when it ends.
  def cli_session_summary(cli_session, cli_sessions)
    safe_join([
      cli_session_projects(cli_session, cli_sessions),
      cli_session_last_used(cli_session),
      safe_join([ "ends ", local_time_tag(cli_session.expires_at, format: :date_only) ])
    ], " · ")
  end

  # What a session may do there, in place of the raw permission names.
  def cli_session_abilities(cli_session)
    scopes = cli_session.scopes
    readable = READABLE_THINGS.values_at(*scopes).compact
    reads = if (CliAccessToken::READ_SCOPES - scopes).empty?
      "reads all data"
    elsif readable.any?
      "reads #{readable.to_sentence(last_word_connector: ' and ')}"
    end

    [ reads, *WRITE_ABILITIES.values_at(*scopes) ].compact.join(" · ").upcase_first
  end

  def ended_cli_session_summary(cli_session)
    how = cli_session.revoked_at ? "Signed out " : "Expired "

    safe_join([
      safe_join([ how, local_time_tag(cli_session.revoked_at || cli_session.expires_at, format: :date_only) ]),
      cli_session_last_used(cli_session)
    ], " · ")
  end

  # What a new password means for whoever is signed in elsewhere.
  def password_changed_detail(session_count)
    browsers = "You stay signed in here, and every other browser is signed out."
    return browsers if session_count.zero?

    "#{browsers} #{pluralize(session_count, 'command line session')} #{session_count == 1 ? 'stays' : 'stay'} signed in: " \
      "sign out below any you don’t recognise."
  end

  private

  def account_field_error(error)
    template = FIELD_ERRORS.dig(error.attribute, error.type)
    template ? format(template, count: error.options[:count]) : "#{error.full_message}."
  end

  def account_field_error_id(field)
    "account_#{field}_error"
  end

  def cli_session_projects(cli_session, cli_sessions)
    return "All your projects" if cli_session.all_projects?

    names = cli_sessions.project_names_for(cli_session)
    case names.size
    when 0 then "None of your current projects"
    when 1, 2 then "#{names.to_sentence} only"
    else "#{names.first(2).join(', ')} and #{pluralize(names.size - 2, 'other project')} only"
    end
  end

  def cli_session_last_used(cli_session)
    used_at = cli_session.last_used_at
    return "never used" unless used_at

    safe_join([ "last used ", tag.time("#{time_ago_in_words(used_at)} ago", datetime: used_at.utc.iso8601) ])
  end
end
