# frozen_string_literal: true

require "json"

namespace :logister do
  namespace :postgres do
    desc "Show or run the nightly PostgreSQL storage reclamation pass. Defaults to a dry run. " \
         "Use DRY_RUN=false CONFIRM=reclaim to run it now; outside the window also set IGNORE_WINDOW=true."
    task reclaim_storage: :environment do
      dry_run = ActiveModel::Type::Boolean.new.cast(ENV.fetch("DRY_RUN", "true"))
      abort "Refusing to reclaim storage without CONFIRM=reclaim" if !dry_run && ENV["CONFIRM"] != "reclaim"

      result = Logister::PostgresStorageReclamation.call(
        dry_run: dry_run,
        ignore_window: ActiveModel::Type::Boolean.new.cast(ENV.fetch("IGNORE_WINDOW", "false"))
      )
      puts JSON.pretty_generate(result)
    end
  end
end
