# Telemetry Storage and Retention

Logister uses PostgreSQL for app data and hot event detail, Redis for cache and Sidekiq, ClickHouse for analytics rollups, and optional S3 storage for cold telemetry archives.

For Redis durability, queue isolation, and database pool sizing, see [Redis, workers, and database pools](redis-worker-operations.md).

## ClickHouse Readiness

`/health/clickhouse` checks the schema-v2 append tables, deduplicated logical fact views, typed minute/hour views, and required column types—not only that ClickHouse answers `SELECT 1`.

Use the idempotent schema repair task after provisioning ClickHouse or upgrading an existing Logister installation:

```sh
bin/rails logister:clickhouse:schema:repair
bin/rails logister:clickhouse:schema:status
```

The repair task creates missing objects, adds compatible typed columns, updates event-type enum drift, and fails if the final schema is not ready. It intentionally does not recreate the v1 materialized rollups: a materialized view fed directly from an at-least-once append table can permanently inflate averages and percentiles after an ambiguous replay. `bin/release` always invokes repair and receives a no-op result when ClickHouse is disabled. Set `LOGISTER_CLICKHOUSE_MIGRATION_USERNAME` and `LOGISTER_CLICKHOUSE_MIGRATION_PASSWORD` when schema DDL should use a separate operator account from normal inserts and analytics queries.

The canonical schema lives in `docs/clickhouse_schema.sql`. `events_raw` and `spans_raw` are append/replay tables; product queries use `event_facts_v2` and `span_facts_v2`, which select one projector version per project and telemetry UUID. Typed metric, transaction, error, log, check-in, and request-span minute/hour views are derived from those logical facts. The existing `logister:clickhouse:schema:load` task remains an alias for the same create-and-repair behavior.

Use `LOGISTER_CLICKHOUSE_MODE=dual_write` or the **Copy new events** step under **Instance settings → Analytics store** only while the analytics copy is being populated and verified. Dual write continues serving supported dashboard analytics from PostgreSQL, so it does not improve slow overview graphs by itself. Retained PostgreSQL events and spans can be copied with idempotent, bounded backfills:

```sh
SOURCE_COMPLETE_FROM=2026-06-01 CONFIRM=backfill \
  bin/rails 'logister:clickhouse:events:backfill[2026-06-01,2026-06-08]'
SOURCE_COMPLETE_FROM=2026-06-01 CONFIRM=backfill \
  bin/rails 'logister:clickhouse:spans:backfill[2026-06-01,2026-06-08]'
```

Both bounds are required. `SOURCE_COMPLETE_FROM` is an operator assertion backed by a retained-source inventory, verified archive manifest, or restored snapshot proving PostgreSQL is complete from that instant. Without it, the task may populate ClickHouse but will not certify watermarks: matching two partially retained stores is not historical completeness. Use `PROJECT_UUID=<uuid>` to limit a run to one tenant. Reconciliation is capped at 50,000 project/signal/hour buckets by default; split the range or projects, and use `ALLOW_LARGE_BACKFILL=1` only for a deliberately capacity-reviewed bulk run. The task output reports `verified`, `mismatch`, and `incomplete_deliveries` bucket counts. Do not switch reads until every requested bucket is verified and no projector delivery remains active.

The admin diagnostic compares logical UUID counts and an explicit canonical `UInt128` identity checksum over completed hourly buckets. Runtime routing requires an exact watermark for every requested project × signal × overlapping hour—including verified-zero sparse hours—and enforces the correct signal/destination pair. A successful query, one observed hour, or a table-wide count does not authorize a larger range. `ClickhouseCoverageSealerJob` runs hourly and rechecks the two most recently closed hours for projects with source, outbox, or nonzero watermark activity in that lookback. It seals empty signals for active tenants, skips wholly dormant tenants, processes projects in restartable pages, and relies on the recurring root run to repair a lost continuation. Open hours and inactive ranges without evidence fail closed to PostgreSQL. Watermarks older than the 90-day ClickHouse/read horizon are pruned by telemetry-ledger cleanup unless an incomplete delivery still needs the bucket. Raw ClickHouse facts retain 120 days, leaving a 30-day safety margin so TTL merges cannot delete a row while a 90-day watermark can still authorize it; schema repair applies the TTL change to existing raw tables.

Dashboard, Explorer, Insights, and performance responses expose the selected source, coverage ratio, freshness boundary, gaps, and sampled dual-read result. After the stable-window check passes, switch to `read_preferred` and restart web and worker processes; incomplete capabilities continue using PostgreSQL. The legacy `LOGISTER_CLICKHOUSE_ENABLED=true` setting selects only `dual_write`, so remove it when using `LOGISTER_CLICKHOUSE_MODE` or UI-managed settings.

No retained source rows and no watermarks is not proof of an empty historical range:
PostgreSQL retention may already have removed its replay copy. Such ranges fail closed
to PostgreSQL until an explicit delivery watermark exists.

Set `LOGISTER_CLICKHOUSE_DUAL_READ_SAMPLE_RATE` to a value from `0` to `1` during cutover. The default `0.01` deterministically compares one percent of complete ClickHouse reads with the equivalent PostgreSQL result and emits `clickhouse.dual_read.logister`. Use `0` after the evidence window or when PostgreSQL no longer retains the shadow range.

Transient ClickHouse failures open a cache-backed circuit after the configured threshold. While open, Logister skips requests for a short interval; one half-open probe then closes the circuit on success or reopens it on failure. The ClickHouse installation diagnostic exposes the current state, failure count, recovery time, and last canonical failure signature. Failure signatures remove row bodies, identifiers, row numbers, and timestamps so one outage is throttled as one failure shape.

## PostgreSQL partition maintenance

`IngestEventsPartitionMaintenanceJob` runs daily on the `maintenance` queue and idempotently creates the configured future monthly `ingest_events` partitions. PostgreSQL sends uncovered timestamps to the default partition instead of failing ingestion. The Redis & jobs diagnostic reports default-partition row counts grouped by month, earliest/latest timestamps, and whether the partition is drain-ready. If a target month contains default rows, automatic creation is intentionally blocked until an operator moves those rows; this avoids an unsafe implicit table rewrite during routine maintenance.

### Retiring expired months

Retention deletes rows, but a past month's partition keeps its disk space: new events go to the current month, so the freed space is never reused. A monthly partition is *expired* once its whole range is older than the longest hot-event retention window of any project (at least the 30-day default), plus one day.

The same daily job, at 00:20 UTC, detaches and drops an expired partition when it is empty. It takes a short `ACCESS EXCLUSIVE` lock on `ingest_events` (2-second lock timeout), rechecks that the partition is empty while holding it, and skips the month until the next run if the lock is busy. `DETACH PARTITION` also refuses a partition that error occurrences, error groups, or check-in monitors still reference.

Expired months usually are not empty. Error events stay while their group is open, and closed groups are kept forever unless the project sets an error retention window. Error occurrences, error groups and check-in monitors reference those rows, so the partition cannot be dropped. Compacting it keeps them and returns the rest of the file. The nightly [storage reclamation](#nightly-storage-reclamation) job does this automatically. List expired partitions and the recommended action (`drop`, `compact`, `keep`, or `wait_for_retention` while a retention run is still active and may delete more rows from those months):

```sh
bin/rails logister:postgres:partitioning:expired
```

`compact` means the partition has at least 256 MB of estimated reclaimable space. Compaction runs `VACUUM (FULL, ANALYZE)` on one partition. It writes a copy of only the live rows, so it needs free disk space for that copy and its indexes. While it reads the old file, it holds an `ACCESS EXCLUSIVE` lock on that partition.

### Each compaction is a short Logister outage

While a partition is being rewritten, Logister stops answering requests, ingest included. The outage lasts as long as the rewrite. That is up to the statement timeout, which is 10 minutes by default for the nightly job.

Every query that cannot rule out the locked month waits until the rewrite ends. That includes the ingest path itself. New events are written to the current month, but before the insert, ingest checks for a duplicate by project and client UUID, with no `occurred_at`. For example, `IngestEventPersistence#existing_event` falls back to `project.ingest_events.find_by(uuid: ...)`. PostgreSQL cannot skip any partition for that lookup, so it waits on the locked one. Waiting ingest requests then fill every web server thread. Pages, the API and `/up` all stop responding, even though `/up` does not touch the database. Lookups by error group, and the projector's foreign-key checks when it records new error occurrences, wait too.

Measured on a hosted instance on 2026-12-14. Five expired partitions, about 20.6 GB in total, were compacted one at a time with a 5-second lock timeout:

| Partition | Rewrite time |
| --- | ---: |
| 2026_06 | 37 s |
| 2026_08 | 42 s |
| 2026_05 | 43 s |
| 2026_09 | 78 s |
| 2026_07 | 116 s |

- Rewrite time grows with the size of the old file. The rows kept are few, so their number hardly matters.
- `/up` was probed every 5 seconds with a 10-second timeout. It timed out on 13 of 42 probes, during four of the five rewrites. The worst was 6 of 12 during the 116-second rewrite. The 37-second rewrite caused none.
- Logister answered again as soon as each rewrite finished. No errors were logged, and ingest returned 201 and 202 responses afterwards.
- The five rewrites returned about 20.5 GB: the volume went from 84% to 64% used. WAL stayed at 1.9 GB.

Clients that send telemetry asynchronously are not slowed down by the stall, but they can lose events during it. For example, an SDK with a 2-second request timeout and a 1,000-event queue sees its requests time out while a rewrite runs. It drops events once its queue fills. Synchronous clients wait or fail for the same period. Choose a window when your applications send the least, and lower `LOGISTER_PARTITION_COMPACTION_MAX_SECONDS` to shorten the worst case. A partition that cannot be rewritten in that time is then skipped as `statement_timeout`, and you can compact it by hand.

### Compacting a partition by hand

Use the manual task when nightly reclamation is turned off, or for a partition it skipped as `rewrite_too_large` or `statement_timeout`. It causes the same [outage](#each-compaction-is-a-short-logister-outage) for as long as the rewrite runs, up to its `STATEMENT_TIMEOUT`. Run it in a quiet window, one partition at a time, after retention has finished deleting from that month:

```sh
bin/rails "logister:postgres:partitioning:compact[ingest_events_partitioned_2026_05]"
DRY_RUN=false CONFIRM=compact LOCK_TIMEOUT=5s STATEMENT_TIMEOUT=30min \
  bin/rails "logister:postgres:partitioning:compact[ingest_events_partitioned_2026_05]"
```

The first command is a dry run that prints the partition size, the estimated reclaimable bytes and the estimated rewrite size. The task refuses partitions that are not expired.

### Nightly storage reclamation

`PostgresStorageReclamationJob` runs once a night on the `maintenance` queue, at the start of `LOGISTER_STORAGE_RECLAMATION_WINDOW` (default `00:45-01:45` UTC). It ends at least 15 minutes before the 02:00 retention sweep, and it does no work outside the window. Each run does two steps, in this order:

1. **Compact expired partitions.** It compacts at most `LOGISTER_PARTITION_COMPACTION_PER_RUN` partitions (default 1) whose recommended action is `compact`, starting with the one that has the most reclaimable space. It reads the candidate list again before each partition. Each compaction is a [short Logister outage](#each-compaction-is-a-short-logister-outage), ingest included, for as long as the rewrite runs.
2. **Prune the retired ledger backlog.** It deletes outbox and delivery rows of sources that retention already retired, up to `LOGISTER_LEDGER_PRUNE_ROWS_PER_RUN` rows (default 1,000,000). Each statement reads at most `LOGISTER_LEDGER_PRUNE_SCAN_IDS` outbox ids (default 50,000) and 500 retired rows. The next night continues from where this one stopped. See [Signal-specific replay buffers](#signal-specific-replay-buffers).

Only one run works at a time: a second run that cannot take the reclamation advisory lock is held as `already_running`.

| Guard | Applies to | Behavior |
| --- | --- | --- |
| Quiet window | Both steps | No compaction starts with less than 5 minutes left. A rewrite's `statement_timeout` is the smaller of `LOGISTER_PARTITION_COMPACTION_MAX_SECONDS` (default 600) and the time left in the window, less 2 minutes. The ledger step stops between statements at the same point. |
| Lock timeout | Compaction | `VACUUM FULL` waits at most 3 seconds for its lock, and new queries on that partition queue behind it meanwhile. If another session holds the partition, the run skips it (`lock_unavailable`) and tries the next candidate. |
| Statement timeout | Compaction | A rewrite that times out is rolled back. The run stops compacting, and that partition is skipped as `recent_timeout` for 7 days. |
| Ledger scan range | Ledger step | Each statement reads one range of at most `LOGISTER_LEDGER_PRUNE_SCAN_IDS` outbox ids and times out after 30 seconds. The saved cursor moves to the end of each range, including ranges with no retired rows, and every other guard is checked again before the next range. A statement that times out is rolled back and stops the step (`statement_timeout`). The next night retries that range. |
| Retention activity | Both steps | Compaction is held while any non-dry-run retention run is queued, running, waiting or retrying (`retention_active`), because it may still delete rows from expired months. The ledger step waits only while a run is `running`, and stops between batches if one starts. |
| Rewrite size | Compaction | A partition whose estimated rewrite (live rows × 2 KB, at most its size) exceeds `LOGISTER_PARTITION_COMPACTION_MAX_REWRITE_MB` (default 1024) is skipped as `rewrite_too_large`. |
| WAL budget | Both steps | The run stops at `LOGISTER_STORAGE_RECLAMATION_WAL_BUDGET_MB` (default 4096) of WAL written by the whole cluster since it started. A compaction is not started if twice its rewrite would cross the budget. |
| WAL retention | Both steps | When a replication slot holds back more than `LOGISTER_STORAGE_RECLAMATION_MAX_RETAINED_WAL_MB` (default 4096) of WAL, for example behind a lagging replica, compaction is held and the ledger step stops (`wal_retention_high`). |
| Disk limit | Both steps | Only when `LOGISTER_POSTGRES_DISK_LIMIT_MB` is set. Used space is the size of the default tablespace (every database on the cluster) plus the WAL directory, or `max_wal_size` if the role cannot list it. A compaction needs room for three times its rewrite plus 1 GB. The ledger step needs room for the rest of the WAL budget plus 1 GB. Otherwise the run skips or holds with `disk_headroom`, or `disk_usage_unknown` if the size cannot be read. |

Set `LOGISTER_POSTGRES_DISK_LIMIT_MB` to the used size at which the volume stops accepting writes. For example, a 100 GB volume that turns read-only at 90% has a limit of `92160`. The database role reads every database's size through `pg_tablespace_size('pg_default')`. Without the limit, the rewrite-size and WAL guards still bound each run.

| Setting | Default | Purpose |
| --- | --- | --- |
| `LOGISTER_STORAGE_RECLAMATION` | `auto` | Set to `off` to turn off both steps. The partition maintenance job then logs `need operator compaction` again. |
| `LOGISTER_STORAGE_RECLAMATION_WINDOW` | `00:45-01:45` | Daily UTC window, `HH:MM-HH:MM`, at most 6 hours, and it may cross midnight. The job is scheduled at its start. Restart workers after changing it. |
| `LOGISTER_PARTITION_COMPACTION_PER_RUN` | 1 | Partitions compacted per night. `0` turns off compaction. |
| `LOGISTER_PARTITION_COMPACTION_MAX_REWRITE_MB` | 1024 | Largest estimated rewrite done automatically. |
| `LOGISTER_PARTITION_COMPACTION_MAX_SECONDS` | 600 | Longest statement timeout for one rewrite, and so the longest outage it can cause. |
| `LOGISTER_LEDGER_PRUNE_ROWS_PER_RUN` | 1000000 | Retired outbox rows handled per night. `0` turns off the ledger step. |
| `LOGISTER_LEDGER_PRUNE_SCAN_IDS` | 50000 | Outbox ids one ledger statement reads, at most 1000000. Lower it if a range times out. |
| `LOGISTER_STORAGE_RECLAMATION_WAL_BUDGET_MB` | 4096 | WAL the cluster may write during one run. |
| `LOGISTER_STORAGE_RECLAMATION_MAX_RETAINED_WAL_MB` | 4096 | WAL held by replication slots above which the run holds. |
| `LOGISTER_POSTGRES_DISK_LIMIT_MB` | unset | Used size at which the database volume stops accepting writes. |

Each run logs one `postgres_storage_reclamation {...}` line and emits the `postgres_storage_reclamation.logister` notification with the same result. A skip or hold that needs a person, such as `rewrite_too_large`, `statement_timeout`, `recent_timeout`, `wal_retention_high`, `disk_headroom` or `disk_usage_unknown`, also logs `postgres storage reclamation needs operator attention`. Holds such as `retention_active`, `outside_window` or `pass_complete` are expected and logged only in the run line.

See what tonight's run would do, from any time of day:

```sh
bin/rails logister:postgres:reclaim_storage
```

The dry run evaluates every guard, names the partition it would compact, and counts up to 5,000 retired ledger rows without deleting them or moving the cursor. To run one pass now, during an approved maintenance window:

```sh
DRY_RUN=false CONFIRM=reclaim bin/rails logister:postgres:reclaim_storage
DRY_RUN=false CONFIRM=reclaim IGNORE_WINDOW=true bin/rails logister:postgres:reclaim_storage
```

The first form refuses outside the configured window. With `IGNORE_WINDOW=true`, the pass gets the window's length from now. Every other guard still applies.

The ledger cursor and the 7-day timeout marks are kept in Sidekiq's Redis under `logister:postgres_storage_reclamation:state` for 120 days. If they are lost, the next run starts a new pass from the first outbox row, which repeats no deletes.

## PostgreSQL analytical transition runbook

ClickHouse ownership does not authorize an application migration to drop PostgreSQL indexes or source rows. Treat each reduction as a separately approved production operation with an observation window, a recorded recreation command, and a rollback threshold.

### Capture query and index evidence

Enable `pg_stat_statements` through the database provider or PostgreSQL configuration, then reset its statistics at the beginning of a representative observation window only if the operator has recorded the prior snapshot. Observe at least 30 days and include a month boundary, retention sweep, archive run, incident investigation, and normal weekday/weekend traffic.

```sql
SELECT
  queryid,
  calls,
  round(total_exec_time::numeric, 2) AS total_exec_ms,
  round(mean_exec_time::numeric, 2) AS mean_exec_ms,
  rows,
  left(query, 500) AS query_sample
FROM pg_stat_statements
WHERE query ILIKE '%ingest_events%'
   OR query ILIKE '%trace_spans%'
ORDER BY total_exec_time DESC
LIMIT 100;

SELECT
  s.schemaname,
  s.relname,
  s.indexrelname,
  s.idx_scan,
  s.last_idx_scan,
  pg_size_pretty(pg_relation_size(s.indexrelid)) AS index_size,
  pg_get_indexdef(s.indexrelid) AS recreate_sql
FROM pg_stat_user_indexes AS s
WHERE s.relname LIKE 'ingest_events%'
   OR s.relname = 'trace_spans'
ORDER BY pg_relation_size(s.indexrelid) DESC;
```

An `idx_scan` of zero is only a candidate signal. Exclude primary/unique indexes, indexes supporting foreign keys or exclusion constraints, and indexes used by rare operator, retention, archive, purge, or incident workflows. Correlate index evidence with normalized `pg_stat_statements` queries and `EXPLAIN (ANALYZE, BUFFERS)` on a restored production-sized copy.

For each approved candidate, save the exact `pg_get_indexdef` output, current size, statistics-reset timestamp, dependent constraints, and rollback threshold. Drop only one index at a time, outside a transaction, during a quiet window:

```sql
SET lock_timeout = '5s';
SET statement_timeout = '30min';
DROP INDEX CONCURRENTLY IF EXISTS public.example_candidate_index;
```

Monitor PostgreSQL latency, buffer reads, CPU, lock waits, ClickHouse fallback rate, retention duration, and archive duration for at least one full workload cycle. Roll back with the recorded definition changed to `CREATE INDEX CONCURRENTLY ...`; do not wait for several removals before evaluating impact. `DROP INDEX CONCURRENTLY` cannot run inside a Rails migration transaction and must remain an operator runbook action.

### Signal-specific replay buffers

These are initial hosted-service targets after 30 consecutive days of complete watermarks and successful sampled reconciliation. A project may choose a longer policy. A retention worker must never remove a source record while any projector delivery for that identity is pending, processing, retrying, or terminal-failed.

| PostgreSQL signal | Initial hot replay target | Required evidence before shortening |
| --- | --- | --- |
| Error occurrence event | 30 days | Error grouping complete; detail/archive lookup verified; ClickHouse `error` hours complete |
| Log event | 7 days | Explorer/Insights equivalence and archive policy verified; ClickHouse `log` hours complete |
| Metric event | 7 days | Custom metric count/value and percentile equivalence; ClickHouse `metric` hours complete |
| Transaction event | 14 days | Insights and transaction fallback equivalence; ClickHouse `transaction` hours complete |
| Check-in observation | 30 days | Monitor derivation complete and missed/error history verified; ClickHouse `check_in` hours complete |
| Trace span | 72 hours | Performance root/child mapping equivalence; ClickHouse `span` hours complete |

Keep idempotency keys and their immutable acceptance metadata for their separate 120-day retry horizon even when the hot source buffer is shorter, and retain projection watermarks for at least the longest user-query and reconciliation window. Retention locks each idempotency key, outbox, delivery set, and source in order; source deletion commits with `source_retired_at`, so a later retry can return its accepted identifiers from the key's acceptance metadata while delivery repair refuses to create work that requires a deleted source. In the same transaction, retention deletes the source's outbox row and its deliveries, which are complete by then, so these two tables follow the hot source buffer instead of the 120-day key horizon. An outbox row whose delivery batch still needs replay is kept.

Sources retired before this pruning existed keep their outbox and delivery rows until their key expires. The [nightly storage reclamation](#nightly-storage-reclamation) job removes them sooner. A pass covers the outbox rows that existed when it began. Each night continues from the saved cursor, within the job's row, time and WAL limits, until the cursor reaches the pass's last outbox id. Rows added after the pass began belong to sources that retention prunes inline. After a full pass, the job waits 30 days before it starts another, to collect rows whose replay protection has since ended. An outbox row whose delivery batch still needs replay is kept.

Most outbox rows are not retired. Once the backlog is gone, about 90% of them belong to sources still inside their retention window, so finding the few retired rows means reading every row in between. The sweep therefore reads the outbox one bounded id range per statement, under a 30-second statement timeout, and moves its cursor to the end of each range even when the range had no retired rows.

**Do not sweep the outbox in one unbounded statement on a shared cluster.** A guard cannot stop a statement that is already running. In December 2026, before the sweep had ranges, a manual run with `LIMIT=100000 BATCH_SIZE=1000` pruned 615,601 rows on a hosted instance. Its last chunk found only 15,601 retired rows, but one statement read outbox ids from about 3.4 million to 13.6 million and ran for 1,374 seconds (23 minutes). For that time, IO pressure on the shared volume averaged about 75% over a minute and 83% over five minutes, which slowed every other application on the cluster.

To run the same sweep by hand, for example with nightly reclamation turned off, use the backlog task. Each run handles at most `LIMIT` retired outbox rows (default 100,000) and reads at most `MAX_IDS` outbox ids (default 1,000,000), in statements of `SCAN_IDS` ids (default 50,000) under the same 30-second timeout. It prints `next_after_id`, the end of the last range it read, and `stopped_by: statement_timeout` if a range timed out. Pass `next_after_id` as `AFTER_ID` to continue. `exhausted` is true once the run reaches the highest outbox id that existed when it started:

```sh
bin/rails logister:telemetry:prune_retired_ledger
DRY_RUN=false CONFIRM=prune_retired LIMIT=100000 MAX_IDS=1000000 AFTER_ID=0 bin/rails logister:telemetry:prune_retired_ledger
```

Deleted rows free space inside these tables for new rows once autovacuum has processed them. The files do not shrink, but the tables stop growing until new rows have used that space. If an incomplete delivery approaches the source-retention boundary, alert and pause deletion rather than converting it into a missing-source terminal failure.

### `trace_spans` decision

The target architecture keeps `trace_spans` unpartitioned only as a 72-hour PostgreSQL replay/detail buffer once ClickHouse performance coverage is proven. This avoids introducing another partition tree for data that is no longer an analytical source. Until that short lifetime is enforced—or if a deployment requires more than 14 days of PostgreSQL span fallback—partition `trace_spans` monthly by `started_at` before material growth. Do not retain an unpartitioned, long-lived span table and assume ClickHouse reads alone will control PostgreSQL bloat.

### Legacy backup removal criteria

Remove `ingest_events_unpartitioned_backup` only when all of the following are recorded in one change ticket:

1. The live partitioned table and verified archives cover every required identity/time range from the backup; counts alone are insufficient.
2. ClickHouse schema v2 is ready, canonical checksum reconciliation passes, and all retained project/signal/hour watermarks are complete.
3. Application code, views, foreign keys, runbooks, and scheduled jobs have no dependency on the backup; `pg_stat_statements` shows no access for the full 30-day evidence window.
4. A fresh encrypted database snapshot exists, restore has been rehearsed, and the backup table's row count, time bounds, and checksum are attached to the ticket.
5. Free-disk headroom is adequate for catalog cleanup, the maintenance window is approved, and rollback ownership/expiry are explicit.

First revoke accidental application access and rename the table during a maintenance window. Observe for seven more days. Then take the final evidence snapshot and issue the explicit `DROP TABLE` with a short `lock_timeout`; table drops are not concurrent and must not be hidden in an application migration. Keep the external snapshot until the documented recovery expiry.

## S3 Archives

Set these in production to use S3 through Rails Active Storage:

```sh
ACTIVE_STORAGE_SERVICE=amazon
AWS_ACCESS_KEY_ID=
AWS_SECRET_ACCESS_KEY=
AWS_REGION=us-east-1
AWS_S3_BUCKET=<your-logister-archive-bucket>
LOGISTER_ARCHIVE_PREFIX=telemetry
```

S3-compatible services can also set `AWS_S3_ENDPOINT` and `AWS_S3_FORCE_PATH_STYLE=true`.

If uploads should stay on local disk while only telemetry archives use S3, leave `ACTIVE_STORAGE_SERVICE=local` and set:

```sh
LOGISTER_ARCHIVE_STORAGE_SERVICE=amazon
```

For the hosted Logister app, use the same env contract with a private bucket, public access blocked, default SSE-S3 encryption, a TLS-only bucket policy, and a lifecycle rule on `telemetry/` that transitions archives to colder storage and expires them after the chosen retention period. Self-hosters can replace only the bucket, credentials, region, endpoint, and prefix values.

Archive hot telemetry without deleting it:

```sh
bin/rails "logister:telemetry:archive[ingest_events,30,PROJECT_UUID]"
bin/rails "logister:telemetry:archive[trace_spans,30,PROJECT_UUID]"
```

Each command advances at most
`LOGISTER_RETENTION_OBJECTS_PER_ATTEMPT` objects, defaulting to 25. If the JSON
result contains `continuation_required: true`, run the same command again. The
manifest keeps its deterministic object keys and resumes confirmed work instead
of loading or restarting the complete archive.

Every non-dry archive is project-scoped and backed by a durable, checksummed
manifest. Untracked global archive uploads are disabled so permanent project purge
can enumerate and verify every object. Manifest objects use keys shaped like:

```text
telemetry/manifests/project=<project-uuid>/archive=<manifest-id>/<record-type>/part-<sequence>-<id-range>.jsonl.gz
```

Run with `DRY_RUN=true` to estimate object counts and bytes without uploading.

## Per-project Retention

Project owners and admins configure retention under **Project settings → Storage & retention**:

1. **Events** sets how long to keep logs, metrics, transactions, and check-ins.
2. **Traces** sets how long to keep request traces and spans.
3. **Closed errors** sets how long to keep resolved, ignored, and archived error groups. Leave it on **Forever** to preserve that history. Open issues are never removed.
4. Turn on **Archive old data**, then **Remove data only after it is archived**. The nightly cleanup writes gzip JSONL exports only while both are on; until then it removes old rows without a copy.

Shortening a period first shows how much data the next cleanup would remove, and saves only after that has been shown. The two archive switches save at once.

The **Archives** group on the same page is the verification surface:

- The status beside the page title reads **On track**, **Not archived**, **Cleaning up now**, or **Needs a look**. A notice below it says what needs a look.
- **Coverage** shows each kind of data, the latest cleanup cutoff, archived-through date, candidate count, archived rows, deleted rows, and status.
- **Archive runs** lists recent exports with their object keys, row counts, bytes, status, and failure messages.
- **Browse archived data** opens Explore › Archive, which searches current hot telemetry first and narrows candidate archive runs for older event evidence.

The production Sidekiq worker schedules `ProjectRetentionSweepJob` daily. It
creates one durable `ProjectRetentionRun` per project and enqueues bounded
continuations on the `archives` queue. Cleanup is project-scoped and uses
`occurred_at` for ingest events, `started_at` for spans, and `last_seen_at` for
closed error groups. A one-minute recovery sweep fences a running attempt whose
heartbeat is stale, reconstructs missing queue work from PostgreSQL, and resumes
the same run identity.

Run a safe dry run for every project:

```sh
bin/rails logister:telemetry:retention
```

Run a dry run for one project:

```sh
bin/rails "logister:telemetry:retention[PROJECT_UUID]"
```

Apply deletion only after reviewing the dry-run output:

```sh
DRY_RUN=false CONFIRM=retention bin/rails "logister:telemetry:retention[PROJECT_UUID]"
```

The confirmed command creates or reuses a durable run and enqueues it; it does
not keep a shell process open until every object finishes. Follow the run in
**Project settings → Storage & retention**. The cleanup group shows its phase,
status, object and row progress, last heartbeat, and retained error. **Archive
runs** loads v2 object keys from normalized object rows in pages of 20; legacy v1
manifests remain readable from their parent JSON.

## Retention run operations

Verify PostgreSQL state before changing queue state. The durable row is the
source of truth; an empty Sidekiq queue does not mean an archive completed.

| Run state | Meaning | Operator action |
| --- | --- | --- |
| `queued` | A bounded attempt is eligible or waiting for its enqueue claim. | Check the `archives` queue and recovery sweep freshness. |
| `running` | One fenced attempt owns external and database effects. | Check heartbeat age before intervening. |
| `waiting` or `retrying` | Work is resumable after a lock or transient dependency failure. | Repair the dependency; the recovery sweep re-enqueues due work. |
| `completed` | Enumeration, upload, verification, cleanup reconciliation, and final policy results are durable. | No repair is required. |
| `failed` | An integrity/source-retirement error or the retry limit stopped automatic progress. | Preserve the manifest and source rows; investigate before creating a successor. |

Inspect recent runs without reading archived payloads:

```sh
bin/rails runner '
ProjectRetentionRun.recent_first.limit(20).pluck(
  :id, :project_id, :status, :phase, :current_scope,
  :objects_completed, :objects_total, :rows_completed, :rows_total,
  :heartbeat_at, :last_error_class, :last_error_message
).each { |row| puts row.inspect }
'
```

If a nonterminal run lost its queue entry, invoke the idempotent recovery sweep.
It fences stale ownership and claims due work; do not edit `attempt_token`,
`fence_version`, or progress columns by hand.

```sh
bin/rails runner 'ProjectRetentionRunRecoverySweepJob.perform_now(Time.current.iso8601(6))'
```

Use these initial budgets unless a production-shaped measurement supports a
different value:

| Setting | Default | Behavior |
| --- | ---: | --- |
| `LOGISTER_RETENTION_OBJECTS_PER_ATTEMPT` | 25 | Maximum upload, verification, or cleanup objects advanced by one job attempt. |
| `LOGISTER_RETENTION_MAX_OBJECTS_PER_MANIFEST` | 100 | Objects in one archive manifest. A larger backlog is archived, verified, and deleted as a series of manifests within the same run. |
| `LOGISTER_RETENTION_STALE_SECONDS` | 900 | Heartbeat age after which recovery fences a running attempt. |
| `LOGISTER_RETENTION_MAX_FAILURES` | 10 | Retry failures before the run becomes terminal. |
| `LOGISTER_RETENTION_ENQUEUE_CLAIM_SECONDS` | 300 | Duplicate-enqueue suppression window for recovery. |

A run continues, one bounded attempt after another, until every manifest it
started is verified and its sources are cleaned up. A backlog is never limited
to one attempt's objects per day. Every verification and cleanup attempt
re-checksums its whole manifest, so the manifest cap keeps attempt cost flat
for a large backlog. Each manifest after the first in a run starts after the
previous manifest's last source ID.

Releases before this change could mark a run `completed` while its manifest was
still enumerating. In that case the objects stayed unverified and nothing was
deleted, and each later run uploaded a new copy of the same first rows. A run
now resumes unfinished manifests owned by completed, cancelled, or superseded
runs, newest first, and records `adopted_from_retention_run_id` in the
manifest's lifecycle metadata. Manifests owned by a failed run are left for
investigation.

Alert on an `archives` queue age that grows across recovery sweeps, a stale
running heartbeat, any terminal run failure, verified archives awaiting source
cleanup, or archive-worker OOM/restart events. Correlated
`project_retention_run.logister` notifications and log records include run,
project, phase, fence, and committed progress identifiers without policy
snapshots, object keys, or source payloads.

Stop recovery and preserve evidence if memory grows with total manifest size,
checksums diverge, a stale attempt issues an effect, cleanup lacks a fresh object
verification, or archive activity increases core queue age. Roll back by stopping
new scheduled/recovery advancement while leaving run rows, manifests, object
checkpoints, provider objects, and source rows intact.

## Legacy Global Hot Pruning

`logister:telemetry:prune_hot` is disabled. Its global delete could bypass
per-project archive requirements and remove replay sources needed by pending,
processing, retrying, or terminally failed outbox deliveries. Use the
per-project retention task above; its dry-run output reports
`protected_by_delivery` before any confirmed deletion.

## Redis Retry Cleanup

If an older deploy left stale ClickHouse jobs in Sidekiq retries, inspect first:

```sh
bin/rails logister:sidekiq:prune_clickhouse_unknown_job_retries
```

Delete only the matched stale retry jobs:

```sh
DRY_RUN=false bin/rails logister:sidekiq:prune_clickhouse_unknown_job_retries
```

## Legacy backup references (3.6.14)

Closed error groups referenced by `ingest_events_unpartitioned_backup` are deferred instead of failing the retention pass. Both dry-run and execution results include `deferred.legacy_backup_error_groups` and `deferred.legacy_backup_count_limited`. The count is capped at the configured batch size; a true limited flag means the count is a lower bound. The durable retention run stores this result. Other eligible groups continue through the existing locked deletion checks.

This is a non-destructive containment measure. Keep backup rows, foreign keys, and archived data until the partition-cutover inventory, row/UUID coverage and checksums, retention eligibility, and a restore rehearsal have been reviewed. Do not remove a foreign key merely to make pruning pass. Run a fresh preview before any later backup retirement. Repeated check-ins and watermark reconciliation reuse existing identities; database uniqueness remains the first-creation race guard.
