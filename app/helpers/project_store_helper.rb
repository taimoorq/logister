# frozen_string_literal: true

# The words of the App Store, Google Play and Cloudflare Pages page.
module ProjectStoreHelper
  STORE_PURPOSES = {
    "app_store_connect" => "Apple’s power and performance reports then sit beside the crashes your app sends.",
    "google_play" => "Play’s releases, crash and ANR rates and anomalies then sit beside the crashes your app sends.",
    "cloudflare_pages" => "Logister keeps these details for an importer that doesn’t run yet."
  }.freeze

  def store_connection_sentence(store)
    app = store.reporting.dig("app", "name").presence || store.setting.external_project_id
    case store.state
    when :not_connected
      store.importer? ? "Not connected yet. #{STORE_PURPOSES.fetch(store.provider)}" : STORE_PURPOSES.fetch(store.provider)
    when :off
      store.importer? ? "The connection is saved, but importing is turned off." : "The details are saved and marked as not in use."
    when :incomplete then "The connection is missing something, so nothing is imported."
    when :failing then "The last import from #{store.title} failed. Logister tries again every 15 minutes."
    when :waiting then "#{store.title} is connected for #{app}. The first import hasn’t finished yet."
    else
      return "The details of #{store.setting.external_project_name} are saved. The importer doesn’t run yet, so send its data over HTTP for now." unless store.importer?

      "Reports for #{app} are imported from #{store.title} every 15 minutes. The last import was #{settings_ago(store.last_imported_at)}."
    end
  end

  def store_connection_pill(store)
    label, tone = {
      off: [ "Off", :neutral ],
      incomplete: [ "Needs a look", :warning ],
      failing: [ "Needs a look", :warning ],
      waiting: [ "Waiting for data", :neutral ],
      connected: store.importer? ? [ "Connected", :success ] : [ "Saved", :neutral ]
    }.fetch(store.state, [ "Not connected", :neutral ])
    settings_pill(label, tone: tone)
  end

  # Who sets the key, and that it never shows here (every store says the same).
  def store_key_help(store)
    if store.importer?
      "An admin of this Logister stores the key on the server in a variable whose name starts with LOGISTER_INTEGRATION_, or one they have allowed. Enter only the name. The key is never shown here."
    else
      "An admin of this Logister sets the variable on the server. Enter only the name, never the token. It is never shown here."
    end
  end

  # What is wrong, by the names the form uses.
  def store_errors(store)
    labels = store.fields.to_h { |field| [ field.name, field.label ] }
    store.setting.errors.map do |error|
      labels.key?(error.attribute) ? "#{labels.fetch(error.attribute)} #{error.message}" : error.full_message
    end
  end

  def store_disconnect_facts(project, store)
    fields = store.fields.select { |field| store.setting.public_send(field.name).present? }.map { |field| field.label.sub(/\AName of the server variable.*/, "variable name").then { |label| label.match?(/\A[A-Z][a-z]/) ? label.downcase_first : label } }
    deleted = [ fields.to_sentence.presence&.then { |list| "The #{list} saved here" } ]
    deleted << "the last imported report" if store.reporting.present?
    {
      stops: (store.importer? ? "#{project.name} no longer imports reports from #{store.title}." : nil),
      deleted: "#{deleted.compact.to_sentence}.",
      stays: "The key on the server, your account at #{store.title}, and every event #{project.name} has received."
    }.compact
  end
end
