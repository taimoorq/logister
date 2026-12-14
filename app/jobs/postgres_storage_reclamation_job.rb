# frozen_string_literal: true

# Nightly, bounded return of PostgreSQL disk space: compacts expired
# ingest_events partitions and prunes the retired outbox and delivery backlog
# inside LOGISTER_STORAGE_RECLAMATION_WINDOW. See
# docs/telemetry-storage-retention.md.
class PostgresStorageReclamationJob < ApplicationJob
  include SidekiqRecurringJob

  queue_as :maintenance
  sidekiq_recurring_schedule(
    key: "postgres_storage_reclamation",
    daily_at: Logister::PostgresStorageReclamation::Settings.from_env.window.daily_at,
    schedule_ttl: 26.hours
  )

  def perform
    result = Logister::PostgresStorageReclamation.call
    Rails.logger.info("postgres_storage_reclamation #{result.to_json}")

    attention = Logister::PostgresStorageReclamation.attention(result)
    if attention.any?
      Rails.logger.warn("postgres storage reclamation needs operator attention: #{attention.to_json}")
    end

    result
  ensure
    reschedule_sidekiq_recurring_job
  end
end
