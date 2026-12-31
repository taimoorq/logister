# Changelog

All notable changes to Logister will be documented in this file.

## v4.3.0 - 2026-12-31

Settings have moved. Project, instance and account settings each open on an overview or a single page, and every setting shows its current value. The old addresses redirect.

### Added

- Instance settings have an overview and a page each for the instance itself, background jobs, users, sign-up, email, the analytics store, archive storage, rate limits, the GitHub App, the public site and self-monitoring. The overview says how your Logister stands and names at most one next step. Services set up through environment variables are shown as they are, no longer as pending.
- A new installation is set up in two steps: its public address, then Redis and a worker. Email, storage and the other services can wait and have no "Skip for now" any more.
- Setting up email, S3 archive storage and the GitHub App are short tasks that check what you typed before saving it. Moving dashboards to ClickHouse is a five-step guide with a review before the switch.
- If a test email fails after you saved new email settings, **Put previous settings back** returns to the ones you had before.
- Project settings have an overview and a page each for general details, people, API keys, source code, the app store or Cloudflare Pages connection, linked projects, storage and retention, your own notifications and rate limits. API keys moved there from Setup.
- **My account** holds your name, email, password and command line sessions on one page. It replaces the profile and security pages.

### Changed

- Deleting a user keeps their API keys in projects that someone else owns. The keys pass to each project's owner and keep working, and the data sent with them stays. Before, both were deleted.
- Deleting a project asks you to type its slug. Deleting a user who owns projects asks for a typed phrase too. Removing, disconnecting and signing out show what stops and what stays before you confirm.
- Shortening a retention period first shows about how many rows the next cleanup removes and whether they are archived.
- Disconnecting a GitHub account can remove its repositories from the project in the same step, and an app store connection can be disconnected instead of only turned off.
- A project's own rate limit shows who set it and when, for changes made from this release on.

### Fixed

- Instance settings open on an installation that nobody has claimed yet when its self-monitoring key was revoked or its monitored project was archived. Every page answered with an error, including the one where you could correct it, and the first administrator could not be created with the setup token.
- Page titles and descriptions no longer show codes such as `&amp;` in place of an ampersand.
- A command line session can be signed out after its owner left the project it was limited to.

### Upgrade Notes

- This release runs two migrations, `20261230120000` and `20261230180000`. Each creates one new, empty table and changes no existing one. Run them before the new version serves requests, for example with `bin/release` from the new image.
- `/admin/installation` and its sections redirect permanently to the new pages, and so do `/profile` and `/users/edit`. Links to `?section=` in project settings, such as those in emails already sent, still open the right page. Browsers remember permanent redirects, so if you go back to an earlier version, clear the browser's cache for your Logister address.
- A settings or profile page that was open during the upgrade may fail to save. Reload it first.
- Some settings are read when a process starts: the public address, email, Redis, ClickHouse, Turnstile, rate limits and self-monitoring. Logister says so after you save one of them. Restart the web and worker processes then, so that all of them use the new value.
- Send yourself a test email from **Instance settings → Email** after upgrading, and check that both messages arrive. The checks for mail, GitHub, S3 and ClickHouse were tested against stand-in responses, not the real services. If you use the other three, open their pages and run the check there as well.
- When you delete a user, their keys in other people's projects stay active. Revoke a key under **Project settings → API keys** if the person may still have a copy.
- No configuration change is required. The API contract version advances to 4.3.0 with the same endpoints and response shapes, so SDKs, `logister-cli` 1.4.0 and `logister-mcp` 0.1.0 remain compatible and no add-on release is required.

## v4.2.1 - 2026-12-29

### Changed

- Run on Ruby 4.1.0. The container image, `.ruby-version` and `Gemfile` all pin it, and the bundle is locked with Bundler 4.1.4, the version Ruby 4.1.0 ships.

### Upgrade Notes

- No migration or configuration change is required. SDKs and CLI clients remain compatible, and no add-on release is required: this release set carries the same `logister-cli` 1.4.0 and `logister-mcp` 0.1.0 as v4.2.0.
- If you run Logister from source instead of the container image, install Ruby 4.1.0 and run `bundle install` before restarting. The `ffi`, `pg` and `prism` gems have no prebuilt packages for Ruby 4.1 yet, so the install compiles them and needs a C compiler and the libffi and libpq development headers.

## v4.2.0 - 2026-12-18

### Added

- List `logister-mcp` as an add-on of the release set. It is a Model Context Protocol server that gives AI coding assistants read-only access to a project's errors and events through the Logister CLI sign-in. Its first release, 0.1.0, belongs to this release set and publishes after the backend and the CLI.
- An add-on can join the ecosystem at a backend release. `listed_from` in `config/ecosystem.yml` names the first backend release whose release set lists it; earlier release sets stay valid without it. A first release starts from baseline `0.0.0` and enters the verified version catalog only when reconciliation has read it from every channel.

### Improved

- CLI and MCP event searches on large projects no longer time out when the filter matches few or no events. The events endpoint (`GET /api/v1/cli/projects/:project/events`) read every event a project had in a month to work out where a follow should resume; it now reads only the requested time range. Responses and cursors are unchanged.
- CLI and MCP searches for error-level events (`level=error`, `level=fatal`) read only the matching events, however long the time range. A partial index on `ingest_events` holds just those events, so it stays small on projects whose events are mostly logs or metrics.

### Changed

- The `cli_api` release contract now covers the controllers under `app/controllers/api/v1/cli/`. A change to one of them alone used to need no release-impact record.
- Release reconciliation maps each npm add-on to its own package. An npm add-on other than the CLI was checked against `logister-js`.

### Upgrade Notes

- This release runs one migration. It builds the partial index on each `ingest_events` partition with `CREATE INDEX CONCURRENTLY`, so ingest and reads continue while it runs. Each build waits for transactions that are already open, so deploy outside the nightly maintenance jobs: storage reclamation (`LOGISTER_STORAGE_RECLAMATION_WINDOW`, `00:45-01:45` UTC by default) and the retention sweep that starts at 02:00. The migration can be resumed: if a deploy stops partway, deploy again and it continues from the indexes already built. Rolling the application back keeps the index.
- The API contract version advances to 4.2.0 with the same endpoints and response shapes, so SDKs and existing CLI versions remain compatible and no SDK release is required.
- This release set carries `logister-cli` 1.4.0, which adds a supported library entry point and fixes saving the sign-in to the macOS Keychain, and the first `logister-mcp` release, 0.1.0.

## v4.1.3 - 2026-12-18

### Added

- Reclaim PostgreSQL disk space every night. `PostgresStorageReclamationJob` runs in a quiet window, `00:45-01:45` UTC by default. Each run compacts at most one expired `ingest_events` partition, then deletes outbox and delivery rows of sources that retention already deleted. Guards on the window, rewrite size, WAL and disk usage bound every run. See "Nightly storage reclamation" in `docs/telemetry-storage-retention.md`.
- `bin/rails logister:postgres:reclaim_storage` shows what the next nightly run would do, and can run one pass by hand.

### Improved

- `bin/rails logister:telemetry:prune_retired_ledger` reads the outbox in bounded id ranges (`SCAN_IDS`, at most `MAX_IDS` per run). A pass that finds few retired rows no longer holds one long query on the database.

### Changed

- Refresh the gem bundle, including Puma 8.2.0, Sidekiq 8.1.8, Thruster 0.1.29, pg 1.7.1, redis 6.1.1 and the AWS SDK, and the npm build dependencies.

### Upgrade Notes

- No migration is required. SDKs and CLI clients remain compatible, and no add-on release is required.
- Nightly reclamation is on by default. Each partition compaction stalls Logister, ingest included, for as long as the rewrite runs, up to `LOGISTER_PARTITION_COMPACTION_MAX_SECONDS` (default 10 minutes). Move the window to your quietest time with `LOGISTER_STORAGE_RECLAMATION_WINDOW`, or set `LOGISTER_STORAGE_RECLAMATION=off` to keep compacting by hand.
- Set `LOGISTER_POSTGRES_DISK_LIMIT_MB` to the used size at which your database volume stops accepting writes. The run then also checks free disk space before each step.
- On a large instance, the first ledger pass reads the whole outbox over one or more nights. If you already cleared the backlog with `prune_retired_ledger`, set `LOGISTER_LEDGER_PRUNE_ROWS_PER_RUN=0` to turn the ledger step off.

## v4.1.2 - 2026-11-19

### Changed

- Run on Ruby 4.0.10. The container image, `.ruby-version` and `Gemfile` all pin it.
- Refresh the gem bundle, including Puma 8.1.2, Thruster 0.1.28 and the AWS SDK, and the npm build dependencies.

### Upgrade Notes

- No migration or configuration change is required. SDKs and CLI clients remain compatible, and no add-on release is required.
- If you run Logister from source instead of the container image, install Ruby 4.0.10 and run `bundle install` before restarting.

## v4.1.1 - 2026-11-06

### Fixed

- Archive-before-delete retention now deletes old telemetry for large projects. A run used to stop after its first 25 archive objects, mark itself complete without verifying them, and delete nothing, and the next run archived the same rows again. Runs now continue until every archive is verified and its rows are deleted, and they finish archives that earlier runs left incomplete.

### Improved

- Archive a large retention backlog in manifests of up to `LOGISTER_RETENTION_MAX_OBJECTS_PER_MANIFEST` objects (default 100), so rows are deleted chunk by chunk and each attempt costs the same.
- Drop empty monthly `ingest_events` partitions once they are older than every project's retention window. Expired partitions that still hold a few rows are listed by `bin/rails logister:postgres:partitioning:expired` and can be compacted with `logister:postgres:partitioning:compact[PARTITION]`.
- Delete a telemetry source's outbox and delivery rows when retention deletes the source. Idempotency keys still answer retried requests for 120 days.

### Upgrade Notes

- No migration or configuration change is required. SDKs and CLI clients remain compatible, and no add-on release is required.
- The first retention run after upgrading can take hours for projects with a large archive-before-delete backlog. Follow it in **Project settings → Data → Archive Center**.
- Deleted rows do not return disk space on their own. After retention catches up, compact expired partitions in a quiet window and clear older outbox and delivery rows with `bin/rails logister:telemetry:prune_retired_ledger`. Both tasks default to a dry run; see `docs/telemetry-storage-retention.md`.

## v4.1.0 - 2026-10-23

### Security

- This release contains security fixes. All self-hosted instances should upgrade to 4.1.0.

### Added

- Send a Content-Security-Policy and a Permissions-Policy on every page. Set `LOGISTER_CSP_REPORT_ONLY=1` to report policy violations without blocking them while you check custom scripts.
- Check request hostnames when `LOGISTER_PUBLIC_URL` or `LOGISTER_ALLOWED_HOSTS` is set. Add trusted proxy addresses with `LOGISTER_TRUSTED_PROXIES`.
- Lock an account after 10 failed sign-ins. It unlocks after one hour or from the emailed unlock link, and the sign-in pages link to the unlock form.
- End idle sessions after `LOGISTER_SESSION_TIMEOUT_MINUTES` (default 120). Sessions started with "Remember me" are not timed out.
- Email users when their password or email address changes.
- Add an instance sign-up policy in **Admin → Installation → Authentication**: open (the default), allowed email domains only, or closed. `LOGISTER_REGISTRATION_MODE` and `LOGISTER_REGISTRATION_ALLOWED_DOMAINS` set the same values.
- Protect `/health/clickhouse` and `/health/release` with `LOGISTER_HEALTH_TOKEN` for monitors and deploy checks. Signed-in admins can still open them. `/up` stays public.
- Show when and from which IP address a CLI login started on the device approval page. Approving now requires choosing at least one project and pressing **Approve**.

### Changed

- New and changed passwords must be at least 12 characters. Existing passwords keep working.
- Sign-in, password reset and confirmation pages respond the same way whether or not an email has an account.
- Unsubscribe links open a confirmation page before unsubscribing. New links expire after 60 days.
- Self-service account deletion is removed. Admins cannot delete the user who claimed the installation.
- The "Viewer" membership role is now labelled "Member". Permissions are unchanged.
- Project integration credentials must be environment variables named `LOGISTER_INTEGRATION_*` or listed in `LOGISTER_INTEGRATION_CREDENTIAL_ENV_ALLOWLIST`. Integration status messages use general categories.
- Connection tests in **Admin → Installation** ask for the password again when you change the server address. SMTP requires STARTTLS when it is turned on.
- Check-in monitor slugs are limited to 200 characters, and each project has a monitor limit. Projects scheduled for deletion stop accepting telemetry.
- Run on Ruby 4.0.9 and refresh the bundle.

### Upgrade Notes

- Run database migrations: this release adds lockable columns to `users` and a requested IP column to CLI device authorizations.
- Set `LOGISTER_HEALTH_TOKEN` in your environment before relying on `/health/*` from monitoring or deploy scripts.
- If `LOGISTER_PUBLIC_URL` is set, requests for any other hostname now return 403. Add extra hostnames to `LOGISTER_ALLOWED_HOSTS`.
- Rename project integration credential variables to the `LOGISTER_INTEGRATION_` prefix, or list the existing names in `LOGISTER_INTEGRATION_CREDENTIAL_ENV_ALLOWLIST`.
- Companion packages have matching releases: logister-ruby 0.6.0, logister-js 0.6.0, logister-python 0.6.0, Logister for .NET 0.5.0, logister-android 0.7.0, logister-ios 0.7.0 and logister-cli 1.3.0. The ingest and CLI contracts stay compatible with earlier package versions.

## v4.0.0 - 2026-09-29

### Release

- Mark the redesigned project experience as the 4.0 major release: shared project navigation, dedicated Issues, Releases, Explore and Settings views, guided project creation and setup, and the triage walkthrough.
- Carry forward the dashboard, release-health, setup and archive query improvements shipped in v3.9.0.

### Upgrade Notes

- This major version marks the UI milestone already available in v3.9.0. It introduces no additional runtime behavior, schema migration or historical backfill compared with v3.9.0; upgrades from earlier versions should still run the normal database migration step.
- Existing telemetry ingestion and CLI wire contracts remain compatible. Companion packages retain their independent versions and the existing release targets; 4.0.0 requires no additional SDK or CLI changes.

## v3.9.0 - 2026-09-29

### Added

- Organize project navigation into shared sections with dedicated Issues, Releases, Explore and Settings views. Show optional destinations when the project has relevant evidence.
- Guide project setup through evidence-backed steps, verification, optional-step skipping, and a cached setup indicator.

### Improved

- Aggregate dashboard signals in one telemetry scan and find projects needing setup with indexed receipt-existence checks.
- Calculate release event counts in one lookback scan and cache release-health panels for one minute. Event counts now cover the labelled last 45 days; introduced/regressed issue counts continue to cover retained history.
- Load mobile navigation and targeted setup checks without unrelated payload, session, mapping or symbol queries. Preserve cache entries across time buckets and avoid repeating failed database computations.
- Capture archive insert fences with indexed source-table maxima, preserving tenant, time, type, delivery-protection and late-insert checks during bounded enumeration.

### Fixed

- Allow optional setup steps to be skipped while preserving completed evidence, and carry supported telemetry time windows into connected-impact links.

### Upgrade Notes

- No schema migration or historical backfill. Existing telemetry and CLI wire contracts remain compatible; this release adds no SDK changes beyond the previously planned 3.8 release set.
- This version includes the navigation/setup changes merged after v3.8.0 was published. Publish a new immutable v3.9.0 artifact rather than moving the existing tag.
- Query reductions do not replace database I/O capacity and ClickHouse coverage checks. See [the performance investigation](docs/page-query-performance.md) for production observations and validation steps.

## v3.8.0 - 2026-09-28

### Added

- Follow an exact connected request with HTTP outcome, recorded duration and its measurement scope, app build/device context, issue ownership, and each project's own release evidence.
- Inspect connected impact from overview, inbox, activity, performance, releases and deployments. Filter either project's release/build, inspect per-project request outcomes and affected mobile installations/sessions, and compare observed errors around a deployment.
- Load connected evidence badges for visible inbox issues, verify observed request evidence for each connection, and optionally include the latest occurrence's related evidence in issue JSON exports.
- Add recipient-authorized related requests to existing error emails and additive bounded metadata to the CLI correlation response.

### Upgrade Notes

- No migrations or historical backfill. Existing instance/project correlation switches control these additive reads; connections grant no access. Older SDK payloads remain supported.
- Android and iOS 0.6.1 add optional HTTP method/status/failure metadata. Durations describe each wrapper's own measurement; client and server times are not added or subtracted. CLI 1.2.1 reviews the enriched contract. Verify package publication before upgrading.
- Reports inspect up to 500 recent eligible anchor records over at most seven days and show coverage and truncation. Counts describe observed evidence, not total traffic, unique people, or proof of root cause. Issue filters and mobile identity counts require retained PostgreSQL occurrence evidence.
- Deployment comparisons are observational, not traffic-adjusted. Exported evidence and delivered email cannot be recalled after permissions change; each new lookup/delivery rechecks current access.
- Disable correlation reads to roll back the new views, or revert the application/SDK independently. Preserve captured telemetry.

## v3.7.2 - 2026-09-25

### Improved

- Use indexed lookups for deep inbox pages, release and JSON filters, occurrence receipts, request-entry traces, deployment history, and Apple symbol artifacts.
- Bound deployment and occurrence lookups, consolidate project statistics, and paginate the admin user list with counts for the visible users.
- Reuse mobile telemetry summaries for 30 seconds, load setup evidence only for the selected platform, and skip unused inbox filters for table-only updates. Integration configuration and failure status refresh on each request.

### Fixed

- Preserve microseconds and tied timestamps when paging inbox results, including older signed cursors, so floating-point rounding cannot repeat a boundary row.
- Count mobile releases using the same normalized release and platform grouping as the displayed rows.

### Upgrade Notes

- Apply the six additive indexes in `20260925120000_add_controller_read_indexes`. Fly runs this migration in the release phase; self-hosted installations should run their normal database migration step. Indexes build concurrently with bounded lock and statement waits, and interrupted builds can be retried.
- Existing SDKs and CLI clients remain compatible; no add-on release or configuration change is required. Cached mobile telemetry summaries can lag ingestion by up to 30 seconds.
- Roll back to the previous application image if needed. The additive indexes can remain in place.

## v3.7.1 - 2026-09-24

### Fixed

- Link Android and iOS apps directly from their backend's Connected projects page. Project dropdowns show names, platforms and slugs; the review step spells out which app sends requests to which backend.
- Choose app and backend environments from styled dropdowns with recent values, common names and an explicit custom-name option. Preserve selections after validation errors and prevent duplicate or reversed mobile connections.
- Show disabled related-request settings alongside existing connections, with links to enable each project.

### Upgrade Notes

- App UI update only. No migrations, ingestion changes or add-on releases are required. Existing project links and permissions remain unchanged.

## v3.7.0 - 2026-09-24

### Added

- Explicit mobile/backend project connections with environment mappings and management audits. Connections never grant access to another project.
- Related requests on an event and through the CLI: parent-span, shared-trace, or shared-request-ID evidence, each project's exact release deployment, and per-signal coverage.
- One bounded correlation-ID contract for current and historical SDK contexts in PostgreSQL and ClickHouse. Conflicting identifiers cannot establish a relationship.

### Fixed

- Keep server/browser entry spans visible when they have a remote parent. Assign child timings to their nearest local request instead of mixing every request in a shared trace.

### Upgrade Notes

- Apply the additive project-link tables, opt-in project setting, and concurrent request-entry index migrations. No historical telemetry rewrite is required.
- Cross-project lookup is off by default. Set `LOGISTER_CROSS_PROJECT_CORRELATIONS=true`, enable each participating project under Settings → Integrations → Project connections, and explicitly map environments.
- Prepare the companion SDK and CLI versions in `config/release-sets/v3.7.0.yml`; existing ingestion clients remain compatible. See `docs/request-correlation.md` for rollout and rollback.

## v3.6.14 - 2026-09-16

### Fixed

- Reuse existing check-in monitor and ClickHouse watermark identities before attempting insertion. Concurrent first creation still relies on the database uniqueness constraint and existing row locks.
- Defer closed error groups referenced by the legacy unpartitioned backup while allowing other eligible groups to be pruned. Retention results report the bounded deferred count; backup rows and foreign keys stay intact.

### Upgrade Notes

- No migration, credential changes, queue clearing, or ingestion contract change. Existing SDKs remain compatible.
- Ruby SDK 0.4.2 is prepared separately with process-local delivery counters, an isolated observer, and bounded shutdown. Publish and verify that gem before upgrading consumers. A drained queue is not proof of server acceptance.
- Review retention dry-run results before execution. Legacy backup retirement still requires verified archive coverage and a rehearsed restore; this release does not drop the backup.
- Roll back to the previous app image if needed. Published image/package references remain pinned to the verified catalog until each new artifact is published.

## v3.6.13 - 2026-09-15

### Improved

- Replaced interpolated CLI deployment and monitor predicates with explicit Arel and parameterized SQL while preserving cursor ordering, inclusive time bounds, and status deadlines.
- Split controller responses, batch ingestion, activity queries, and model recording and lifecycle responsibilities into focused components.
- Simplified artifact-row rendering and grouped setup steps once in memory. Documented RailsForge diagnostic limitations and retained informational suggestions.

### Upgrade Notes

- No migrations, SDK or CLI upgrades, configuration changes, or queue clearing are required. Existing payloads, authorization, telemetry leases, batch ownership, and recovery behavior remain compatible.
- Rollback uses the previous application image. Verify web readiness and worker release identity after deployment.

## v3.6.12 - 2026-09-11

### Changed

- Refresh installation examples and the published ecosystem catalog for the coordinated SDK and CLI releases.
- Recommend CLI 1.1.0 after verifying npm, GitHub, Homebrew and Scoop. The minimum supported CLI remains 0.1.0.
- Validate today's catalog against the current release set while retaining structural validation for historical sets. Allow static documentation and catalog follow-ups after an immutable backend release without requiring another backend version.

### Upgrade Notes

- No schema changes or additional SDK releases are required. Existing telemetry rollout flags remain unchanged.
- Instances that explicitly set `LOGISTER_CLI_RECOMMENDED_VERSION` can update it to `1.1.0` after making that version available to their users.

## v3.6.11 - 2026-09-11

### Improved

- Added opt-in projector admission with three active owners, one waiting native wake hint, and generation-fenced recovery for lost wakeups, expired owners and orphan enqueue reservations.
- Applied cooperative run budgets at safe boundaries, smaller fresh synchronous claims, attempt refunds for unstarted work, and atomic lease renewal before external projection writes. Saved retry bodies remain whole.
- Added a short dependency-failure cooldown and kept retry authority with the PostgreSQL ledger. Scoped worker SQL waits and explicit HTTP write/response limits reduce the time a stalled dependency can hold worker capacity.
- Added CI proof with real Redis, PostgreSQL, Sidekiq and ClickHouse: kill a worker after external success, recover its saved body, and reconcile logical facts and exact delivery counters. Logical facts also remain correct beyond the provider deduplication window.

### Upgrade Notes

- `LOGISTER_BOUNDED_PROJECTOR` defaults to `false`. Complete the ordered-claim and batched-projection rollout checks, then enable it consistently on intake and workers. Existing argument-free jobs remain compatible; no queue cleanup is needed.
- The 25-second budget is cooperative: finish an in-flight unit before yielding. Initial SQL, response, cooldown and fresh-claim limits require normal/peak-load validation; see `docs/telemetry-projector-recovery.md`.
- Disable the flag and restart to restore the prior scheduler. Preserve delivery identities and payloads; the 3.6.10 payload-drain requirement still applies before older-image rollback.
- No SDK changes, new production machines, or new monitor/email reporting. `bundle update --all` was rerun for this release.

## v3.6.10 - 2026-09-11

### Improved

- Added an opt-in projection path that preloads canonical source references and assigns and acknowledges owned delivery batches atomically.
- Persisted a bounded, compressed copy of each ClickHouse HTTP body before sending it, so retries preserve original bytes, membership and deduplication identity without reloading sources.
- Kept watermark counts/checksums in the acknowledgement transaction and retained all source/ledger members needed by incomplete legacy batches.

### Upgrade Notes

- Run the additive `telemetry_projection_batches` migration. `LOGISTER_BATCHED_PROJECTION` defaults to `false`; enable only after all projector workers run compatible code and historical assigned retries have been inspected.
- Turning the switch off stops new payload creation while draining existing records. Before an image downgrade below 3.6.10, verify the payload table is empty. Schema rollback refuses to discard retained bodies.
- Incomplete/terminal batches temporarily retain compressed telemetry; final acknowledgement or daily completed-ledger cleanup removes the copy, and project deletion cascades to it. Missing or modified legacy batch data stops inspectably rather than sending a partial body with an old key.
- No Logister SDK changes or new machines. `bundle update --all` refreshed `aws-sdk-s3` from 1.231.0 to 1.232.0.

## v3.6.9 - 2026-09-11

### Changed

- Logister now reports only its own application errors. SQL metrics and breadcrumbs, request spans and transactions, routine logs, scheduler check-ins, and self-deployment records are disabled at boot and on installation settings refresh.
- Handled ClickHouse and recurring-scheduler failures remain visible as grouped error events with existing throttling and recursion protection. Unhandled job errors use the SDK callback once. Customer project telemetry remains supported.
- The sample telemetry task now sends one sample error, and installation guidance describes the errors-only policy.

### Upgrade Notes

- Pause obsolete check-in monitors on the configured self-reporting project before rollout; do not pause job scheduling or customer monitors. Existing capture settings cannot re-enable non-error self-reporting.
- Preserve historical events and accepted deliveries while old process buffers drain. Verify a controlled error and customer metric ingestion after rollout. No SDK upgrade is required.

## v3.6.8 - 2026-09-11

### Improved

- Added ordered partial indexes for active delivery seeds and fresh project/destination batches, reducing reads through completed delivery history.
- Added an opt-in delivery claim query that preserves due-time, lease, attempt, purge, and destination boundaries while improving ordered access.
- Refreshed compatible AWS dependencies with `bundle update --all`: aws-partitions 1.1286.0, aws-sdk-core 3.256.0, and aws-sdk-kms 1.132.0.

### Upgrade Notes

- Run the additive concurrent-index migration while database I/O and intake health are stable. It bounds lock waits and statement time and repairs its own invalid build residue when retried.
- `LOGISTER_ORDERED_DELIVERY_CLAIMS` defaults to `false`. Verify both new indexes are valid, then enable it on core workers and observe claim time, delivery progress, and intake health. Restore `false` for query rollback; retain indexes during application rollback.
- No SDK changes, event identity changes, queue clearing, or new machines are required. Additional active-row index maintenance increases write cost; measure the read/write tradeoff for your workload.

## v3.6.7 - 2026-09-11

### Fixed

- Scoped error-group event backlink updates and duplicate-race reloads by project, event ID, and canonical timestamp so PostgreSQL can prune unrelated source partitions.
- Used known partition timestamps when synchronizing an error group's latest event, while retaining tenant-scoped lookup for legacy callers that change only the event ID.
- Required an exact source-row update and preserved transactional grouping/notification rollback when the source reference does not match.

### Upgrade Notes

- No migrations, SDK upgrades, queue clearing, or machine changes. Existing event identities and grouping/notification idempotency remain compatible.
- Rollback uses the prior application image. Verify grouping progress and database read pressure after deployment.

## v3.6.6 - 2026-09-11

### Fixed

- Reserved projector and general-job capacity within the existing core worker thread budget so sustained telemetry cannot exclude notifications and maintenance. The combined worker uses equal queue weights.
- Corrected queue-age diagnostics for Sidekiq 8 millisecond timestamps and counted all capsule threads when checking database-pool capacity.
- Added sampled aggregate intake and projector phase timings and SQL counts without recording telemetry contents or SQL text.

### Upgrade Notes

- The core profile defaults to three projector and two general threads. `SIDEKIQ_CONCURRENCY` remains the total; `SIDEKIQ_PROJECTOR_CONCURRENCY` can select a share that leaves general capacity. The archive profile stays at one thread.
- No migrations, queue clearing, or SDK upgrades are needed. Keep `DB_POOL` at total job threads plus two or more. Set `LOGISTER_TELEMETRY_PROFILE_SAMPLE_RATE=0` to disable the default one-percent diagnostic sampling.
- Ran `bundle update --all`; the compatible gem set was already current.

## v3.6.5 - 2026-09-11

### Fixed

- Reduced ingestion contention by accumulating accepted delivery counts and checksums and updating hourly watermarks once at the end of the existing atomic batch transaction.
- Replaced per-event conflict lookups and completion reloads with atomic watermark progress updates.
- Restricted delivery claim locks to delivery rows and kept retries with an existing ClickHouse deduplication key together under a batch-specific transaction lock.
- Allowed ingestion and concurrent ClickHouse writers to share the project fence while preserving exclusive purge ordering.

### Upgrade Notes

- No database migrations or SDK/CLI upgrades are required. Existing delivery identities, retry leases, deduplication tokens, counters, and purge tombstones remain compatible.
- Rollback uses the previous application image without rewriting telemetry or clearing queues. Measure ingestion latency, database lock waits, backlog progress, and web readiness after rollout.

## v3.6.4 - 2026-09-11

### Changed

- Updated Ruby dependencies to their latest compatible releases.
- Increased the hosted Fly web process to six shared CPUs and 1.5 GiB of memory.

### Fixed

- Constrained JSON to the compatible 2.x series because Rails 8.1 passes positional parsing options that JSON 3 no longer accepts.

### Upgrade Notes

- No database migrations or client upgrades are required. SDK and CLI contracts are unchanged.
- The hosted web sizing update does not change worker sizing or address database lock contention.

## v3.6.3 - 2026-08-11

### Fixed

- Reused the first durable candidate and delivery-protection count snapshot across bounded retention continuations instead of repeating multi-million-row PostgreSQL counts before every object slice.
- Carried recovered and direct deletion totals forward across continuation checkpoints so the terminal retention result remains cumulative.

### Upgrade Notes

- No database migrations or client upgrades are required. Existing manifests, uploaded objects, durable runs, fences, and cleanup checkpoints resume in place.
- Deploy this patch before continuing a large manifest recovery. The first completed count snapshot remains the run-level diagnostic baseline; current policy and protection state are still rechecked transactionally before each source deletion.

## v3.6.2 - 2026-08-11

### Fixed

- Separated immutable retention cutoff time from live operational time so durable run heartbeats, continuation availability, failures, completion, archive source cleanup, and retention policy audit fields reflect when each transition actually occurred.
- Kept Fly release verification compatible with both supported standby metadata representations while still requiring started healthy app, core-worker, and archive-worker process groups.

### Upgrade Notes

- No database migrations or client upgrades are required. Existing archive manifests, durable runs, cleanup checkpoints, and stored objects remain compatible.
- Deploy this patch before resuming a large multi-attempt retention run so checkpoint freshness and operator-visible completion times remain truthful throughout recovery.

## v3.6.1 - 2026-08-11

### Added

- Added a durable, fenced project-retention run ledger with bounded continuations, per-object source-cleanup checkpoints, stale-attempt recovery, and truthful Archive Center progress.
- Added a dedicated concurrency-1 archive worker profile for hosted deployments while retaining the combined Sidekiq profile for smaller self-hosted installations.

### Fixed

- Replaced recursive composite-reference predicates and whole-manifest object materialization that could overflow the Ruby stack or exhaust a worker at large archive sizes.
- Fixed worker database-pool readiness enumeration across both Sidekiq Redis Client and redis-rb adapters, and made v2 archive search/catalog reads use normalized object rows.

### Upgrade Notes

- Run database migrations before restarting web and workers. This release adds `project_retention_runs`, links archives to durable runs, and adds per-object cleanup checkpoint fields.
- Hosted deployments should run `config/sidekiq-core.yml` and `config/sidekiq-archives.yml`; the archive process needs a database pool of at least 3. Existing self-hosted deployments can continue using `config/sidekiq.yml`.
- Preserve existing manifests and provider objects during rollout. The recovery sweep adopts resumable unlinked v2 manifests, fences stale attempts, and resumes bounded work without requiring an SDK or ingestion-format change.

## v3.6 - 2026-08-09

### Added

- Added a versioned telemetry evidence envelope for mobile capture, symbolication, reporting-period, producer, and delivery provenance while preserving compatibility with existing SDK payloads.
- Added capability-aware Android and iOS project experiences, mobile release coverage, and auditable access to retained original evidence.
- Added an ecosystem release-impact manifest so public API changes carry explicit, independently versioned decisions for every supported add-on.

### Changed

- Separated backend CI from release promotion. A version-changing commit on `main` now creates the release tag, and the tag workflow promotes one immutable container digest to Fly, GHCR, Docker Hub, and optional Quay mirrors.
- Added public release identity and reconciliation checks for app version, Git revision, contract digests, database migrations, worker processes, and dark-launch feature flags.

### Upgrade Notes

- Run database migrations before restarting web and worker processes. This release adds evidence-access auditing and updates Apple symbol artifact state handling.
- Keep the additive telemetry evidence capabilities dark until the matching Android `v0.4.0` and iOS `v0.4.0` releases are verified in their public channels.
- Existing Ruby, JavaScript, Python, .NET, and CLI clients remain compatible and do not require a coordinated version bump for this backend release.

## v3.5 - 2026-08-09

### Added

- Added read-only CLI API routes for token/session diagnostics, traces, check-in monitors, deployments, Insights summaries, metric catalogs, and exact single-metric queries.
- Added project- and filter-bound cursor pagination, reliable created-at event polling for follow mode, bounded server-redacted event/trace responses, and stable public UUIDs for check-in monitors.
- Added coverage-aware ClickHouse trace and analytics reads with PostgreSQL fallback, shared web/CLI Insights caching, and per-token CLI read limits with retry headers.

### Changed

- Expanded browser-approved CLI tokens with read-only scopes for traces, monitors, deployments, Insights, and metrics while leaving error-group mutations outside the default scope set.
- Hardened existing CLI project, event, summary, and issue reads with strict ranges, limits, searches, signed cursors, neutral tenant-safe errors, semantic redaction, and throttled token-use writes.
- Published OpenAPI contract 3.5. New capability flags are runtime-configurable and fail closed unless explicitly enabled.

### Upgrade Notes

- Run database migrations before restarting web and worker processes. The monitor UUID backfill is batched, cursor indexes are built concurrently per telemetry partition, and interrupted index builds resume from compatible completed children.
- Deploy with `LOGISTER_CLI_FEATURE_TRACES`, `LOGISTER_CLI_FEATURE_MONITORS`, `LOGISTER_CLI_FEATURE_DEPLOYMENTS`, `LOGISTER_CLI_FEATURE_INSIGHTS`, and `LOGISTER_CLI_FEATURE_METRICS` unset or `false`. Enable them only after CLI `v1.0.0` is published and verified through every supported package channel.
- Keep `LOGISTER_CLI_RECOMMENDED_VERSION=0.1.2` during the disabled-capability deployment. Change it to `1.0.0` only after npm, GitHub Releases, Homebrew, and Scoop all serve the verified immutable release.
- Existing CLI tokens retain their previous scopes. Users must log in again before using a newly enabled read group.

## v3.4 - 2026-07-26

### Added

- Added an explicit local self-monitoring project relationship for Ruby projects, configurable during project creation or from Admin → Installation → Observability, with a dedicated API key, encrypted fallback configuration, and tailored setup guidance.
- Added internal telemetry provenance and a bounded feedback-depth policy so Logister can retain diagnostics about its own delivery failures without recursively re-triggering the same downstream systems.

### Fixed

- Prevented ClickHouse-originated failures from being mirrored back to ClickHouse and notification-originated failures from creating repeated notifications, deployment indexing, or check-in alerts.
- Normalized ClickHouse connection, timeout, TLS, and URI failures into the application error contract while suppressing automatic SDK reporting inside ClickHouse ingest jobs.

### Upgrade Notes

- Run the database migrations before restarting web and worker processes. This release adds the installation's self-monitoring project and API-key relationships.
- Existing installations remain unlinked by default. An application administrator can opt in by selecting an active Ruby project under Admin → Installation → Observability.
- Upgrade `logister-ruby` to `v0.3.1` when it is available to use the public scoped reporting-suppression API in other Ruby applications.
- Because this is a stable release, the main-branch release workflow publishes `v3.4`, `latest`, and short-SHA container tags after CI, deployment, and health checks pass.

## v3.3 - 2026-07-26

### Added

- Added reusable project-experience profiles with Android and iOS mobile inboxes, typed detail sections, mobile impact summaries, profile filters/sorts, and signed keyset pagination.
- Added release-scoped private R8 mapping uploads and Android deobfuscation status, plus optional Google Play Developer Reporting imports with explicit metric provenance and freshness.
- Added an Apple diagnostics inbox and event workbench with reported/crash/hang/termination semantics, triggered-thread and binary-image evidence, symbol coverage, Apple release/device filters, and profile-specific setup health.
- Added opt-in MetricKit ingestion with replay-safe event IDs, private dSYM artifact validation and lifecycle states, and App Store Connect power/performance imports with explicit provenance and freshness.
- Added a recurring 15-minute App Store Connect import sweep while retaining manual sync and visible last-attempt, last-success, freshness, and bounded error states.

### Changed

- Versioned the mobile ingest vocabulary and added stable Android failure-point grouping, queryable occurrence dimensions, honest handled/fatal/ANR classification, and completeness states for installation and session impact.
- Versioned the iOS telemetry vocabulary, kept manual captures truthful as handled reports, added Apple-native grouping evidence, and made client-supplied event UUIDs idempotent at the partitioned ingest boundary.

### Upgrade Notes

- Run the database migrations before restarting web and worker processes. This release adds mobile impact/grouping fields to error occurrences and groups, private Android mapping-file storage, and private Apple symbol-artifact metadata.
- Existing installations can upgrade directly. Rebuild the application or pull the `v3.3` container so the mobile project profiles, refreshed assets, and Android and Apple production integrations are included.
- Because this is a stable release, the main-branch release workflow publishes `v3.3`, `latest`, and short-SHA container tags after CI, deployment, and health checks pass.

## v3.1 - 2026-07-26

### Added

- Added a dedicated project Archive search page for finding recent telemetry first and identifying archive runs that may contain older evidence, with legacy settings URLs redirected to the new location.
- Added a WCAG 2.2 AA contrast contract for semantic text, control, focus, selection, and status colors so accessibility regressions fail in the test suite.

### Changed

- Reorganized project navigation and settings around clearer task-based sections, stronger selected states, more visible setup and archive entry points, and direct links back to the settings that control each feature.
- Updated the application runtime to Ruby 4.0.6 and refreshed Bundler and frontend build dependencies.
- Reworked the repository and self-hosting guidance around shorter setup paths, direct ingest verification, current package links, and version-independent container examples.
- Clarified ClickHouse activation throughout Admin → Installation and the operator docs: `dual_write` continues serving dashboard analytics from PostgreSQL, while `read_preferred` moves supported reads to ClickHouse with PostgreSQL fallback.

### Upgrade Notes

- No database migrations are required for this release.
- Existing installations can upgrade directly. Rebuild the application or pull the `v3.1` container so the Ruby 4.0.6 runtime and refreshed assets are included.
- ClickHouse operators should keep `dual_write` only for backfill and coverage verification, remove the legacy `LOGISTER_CLICKHOUSE_ENABLED` override, and select `read_preferred` before expecting supported overview graphs to read from ClickHouse.
- Because this is a stable release, the main-branch release workflow publishes `v3.1`, `latest`, and short-SHA container tags after CI, deployment, and health checks pass.

## v3.0.1 - 2026-07-25

### Fixed

- Fixed the Installation candidate-check button under per-form CSRF protection by keeping verification submissions on the settings form's token-scoped URL.
- Prevented upgraded instances from being trapped in fresh-install checks when an existing administrator opens Admin → Installation; the navigation gate now applies only to administrators created through the one-time `/setup` flow.

### Upgrade Notes

- No database migrations are required for this release.
- Existing installations can upgrade directly; the patch preserves their current settings and removes the accidental onboarding lock.
- Because this is a stable release, the main-branch release workflow publishes `v3.0.1`, `latest`, and short-SHA container tags after CI, deployment, and health checks pass.

## v3.0 - 2026-07-25

### Added

- Added a one-time `/setup` claim flow that creates the first confirmed application administrator and continues into a durable, resumable Admin → Installation workflow.
- Added encrypted database-backed configuration fallbacks, environment-variable precedence indicators, redacted audit history, and diagnostics for Redis/Sidekiq, SMTP, ClickHouse, archive storage, GitHub App, Turnstile, public-site analytics, and self-observability.
- Added browser-approved Logister CLI authentication with user-scoped access tokens, capability discovery, project and event reads, error-group exports, and AI context bundles.
- Added ClickHouse schema repair, idempotent backfill, one-minute analytics rollups, and a coverage gate before read-preferred cutover.

### Changed

- Reworked installation around two required core checks, outcome-based optional add-ons, and a consistent Configure → Apply → Verify or skip path that remains available after onboarding.
- Made public API limits and self-observability thresholds configurable through Admin → Installation or their existing environment variables.
- Added a screenshot-backed self-hosted onboarding guide with separate paths for fresh installs, optional services, and later configuration maintenance.
- Updated PostgreSQL ingest-event partition operations to recognize the deployed post-cutover state and reject unsafe repeated cutover or backfill commands.
- Updated public release references, OpenAPI metadata, structured data, and container examples for the stable `v3.0` release.

### Fixed

- Prevented ClickHouse read-preferred mode until the enabled effective configuration passes schema and stable-window coverage checks.
- Required SMTP settings to be saved before direct and queued delivery tests, and kept sensitive runtime values out of parameter filters, logs, diagnostics, and audit history.
- Validated positive public API rate limits and nonnegative self-observability thresholds before applying configuration.

### Upgrade Notes

- Run the Rails database migrations before starting this release. Version 3.0 adds CLI access-token and device-authorization tables, persistent installation settings and history, and monitor pause state.
- Restart both Rails web and Sidekiq worker processes after changing settings marked Restart required. Existing nonblank environment variables continue to override encrypted UI fallbacks.
- Rebuild the public docs after updating the app so OpenAPI metadata, AI-readable files, screenshots, and `v3.0` image references stay aligned.
- Because this is a stable release, the main-branch release workflow publishes `v3.0`, `latest`, and short-SHA container tags after CI, deployment, and health checks pass.

## v2.9 - 2026-06-27

### Changed

- Split public submission token extraction, rate limiting, and mobile token scope enforcement into focused services behind the existing ingest controllers.
- Cleaned public documentation indexes so durable user and operator docs stay separate from local planning artifacts.
- Updated public release references, OpenAPI metadata, and structured data for the `v2.9` image tag.

### Fixed

- Hardened error grouping against duplicate occurrence races and repeat processing so counters, event back-links, and notifications stay idempotent.
- Added per-project retention locking for non-dry-run cleanup jobs to prevent overlapping archive and delete passes.

### Upgrade Notes

- No database migrations are required for this release.
- Rebuild the public docs after updating the app so OpenAPI metadata, AI-readable files, and versioned image references stay aligned.

## v2.8 - 2026-06-21

### Added

- Added Archive Center to project Data settings with Overview, Coverage, Catalog, and Search Archives paths for verifying archived telemetry.
- Added archive search across hot events, trace spans, and candidate archive runs so older incident evidence can be located from the Data settings area.
- Added compact docs screenshot previews with dismissible full-screen inspection for public documentation screenshots.

### Changed

- Reworked retention archive settings around Archive retained data and Require archive before deletion so protected cleanup behavior is clearer.
- Collapsed saved retention policy settings into a compact summary row that expands back into the full form when users need to edit it.
- Updated public docs, AI-readable docs, and screenshots for the Archive Center workflow.

### Fixed

- Fixed archive search time filtering to build timestamp comparisons with Arel so static security checks no longer flag dynamic SQL.

### Upgrade Notes

- Run the Rails database migrations before starting the new version.
- Rebuild the public docs after updating the app so OpenAPI metadata, screenshots, AI-readable files, and versioned image references stay aligned.

## v2.7.2 - 2026-06-21

### Added

- Added durable product documentation guidance for Codex agents and future docs updates, including task-first structure, source-backed version freshness, and review checklists.
- Added public screenshot assets and richer Cloudflare docs coverage for dashboards, project workflows, data retention, notifications, Cloudflare Pages telemetry, and self-hosted use cases.
- Added `bin/sync-doc-versions` so Rails app copy, public docs, and Cloudflare docs can keep SDK package versions aligned with companion repo metadata.

### Changed

- Reworked public docs around focused setup, verification, and troubleshooting pages instead of long planning-style narratives.
- Tightened Rails app setup, activity empty states, monitor empty states, notification settings, retention settings, project cards, and product tour copy so users see the next action quickly.
- Pointed Cloudflare Pages, Android, and iOS project help links at their public integration docs while keeping SDK release versions independent from the Rails app release.
- Updated self-hosting and AI-readable release references for the `v2.7.2` image tag.

### Fixed

- Fixed stale app/docs package references by syncing iOS, Android, Ruby, Python, JavaScript, and .NET SDK versions from their companion repos during docs builds.
- Clarified that Cloudflare Pages importer settings prepare a future importer, while manual HTTP telemetry is the working path today.

### Upgrade Notes

- No database migrations are required for this release.
- Rebuild the public docs after updating the app so `llms.txt`, `llms-full.txt`, OpenAPI metadata, screenshots, and versioned image references stay aligned.

## v2.7.1 - 2026-06-20

### Added

- Added short-lived mobile ingest tokens for Android and iOS SDKs so mobile apps no longer need compiled-in Logister project API keys.
- Added a server-authenticated `POST /api/v1/mobile_ingest_tokens` endpoint that mints scoped, expiring mobile tokens bound to platform, service, environment, release, session, and allowed event types.
- Added OpenAPI, setup-page, and mobile add-on docs for backend-backed mobile token providers.

### Changed

- Updated Android and iOS setup guidance for `logister-android` `0.1.2` and `logister-ios` `0.1.2`.
- Enforced token-bound mobile context on ingest events, spans, and check-ins before telemetry is accepted.

### Fixed

- Prevented mobile tokens from minting new tokens or writing deployment records.
- Rejected expired, revoked, parent-revoked, archived-project, wrong-scope, and context-conflicting mobile telemetry with explicit diagnostics.

### Upgrade Notes

- Run the Rails database migrations before starting the new version; this release adds `mobile_ingest_tokens`.
- Update Android and iOS apps to fetch short-lived mobile ingest tokens from a trusted backend instead of shipping Logister project API keys in app binaries.

## v2.7.0 - 2026-06-20

### Added

- Added purpose-based project email notifications for reopened errors, frequent error thresholds, error milestones, assignment and status workflow changes, missed and recovered monitors, project-wide spikes, p95 performance thresholds, release summaries, usage warnings, and retention/archive failures.
- Added a shared project notification dispatcher with per-kind delivery records, dedupe keys, hourly caps, quiet hours, environment/severity/status filters, and SES-compatible notification headers.
- Added monitor, project health, release, workflow, usage, and retention notification jobs, including retention failure emails when archive exports or cleanup need attention.
- Added focused public docs for notification paths, data retention and archive jobs, GitHub source lookup diagnostics, and Cloudflare Pages telemetry/importer settings.
- Added durable docs-authoring guidance for hub pages, focused subpages, and removing completed planning artifacts after shipped behavior is represented in product docs.

### Changed

- Reworked project notification settings into purpose-specific paths so users choose the reason they want email before tuning individual controls.
- Reordered the main dashboard into Overview and Projects tabs, with the Explorer and Needs Attention areas prioritized side by side and project signal summaries moved to the Projects tab.
- Simplified Project Home by removing redundant summary cards and restoring the error-groups view where recent errors had overloaded the page.
- Updated public self-hosting references for the `v2.7.0` release image tag.
- Removed completed planning documents that had become stale after the shipped behavior moved into the app, changelog, docs, tests, and agent guidance.

### Fixed

- Improved GitHub source lookup troubleshooting by documenting attempted repository, path, ref, and runtime-prefix failures such as doubled `app/app` paths.
- Wrapped telemetry archive upload errors with object-key context and surfaced archive failures through retention notification jobs.
- Removed duplicate dashboard/event mix and environment visualizations that repeated other dashboard signals.

### Upgrade Notes

- Run the Rails database migrations before starting the new version; this release expands `project_notification_preferences` with notification path, threshold, filter, quiet-hours, and delivery-limit settings.
- Keep at least one worker process running and SMTP configured before enabling project notification paths that send email.

## v2.6.1 - 2026-06-19

### Added

- Added project-scoped GitHub App installation links so project owners and admins can explicitly link available installations and choose repositories per project.
- Added project admin permissions for integration, team, API key, notification, and data settings without granting destructive project ownership controls.
- Added JSON export for error groups, with summarized occurrence counts by default and an option to include the latest 50 occurrences for AI-assisted diagnosis.

### Changed

- Reworked the project Integrations page around connected repositories, linked installations, available repository selection, and advanced manual repository mappings.
- Updated project navigation so core project pages share a consistent header, with lower-traffic Events, Performance, and Monitors pages grouped under More.
- Updated public self-hosting references for the `v2.6.1` release image tag.

### Fixed

- Prevented GitHub repositories from being auto-connected by project names, sole synced repos, or telemetry guesses; source lookup now waits for an explicit project mapping.
- Fixed Turbo/Stimulus handling for error JSON exports so downloads do not navigate the error detail frame.

## v2.6.0 - 2026-06-18

### Added

- Added a dedicated project Setup page with a setup checklist, API key management, ingest endpoint guidance, and condensed integration instructions.
- Added goal-oriented project navigation with deliberate Streamline icons for Home, Inbox, Events, Performance, Insights, Deployments, Monitors, Setup, and Settings.

### Changed

- Reorganized project Settings into concise General, Notifications, Team, Integrations, Data, Admin, and Danger sections instead of one dense settings surface.
- Reworked project redirects and product tours so creation, API keys, integrations, team management, retention, and admin changes return users to the most relevant Setup or Settings section.
- Renamed user-facing Activity navigation and dashboard copy to Events for logs, metrics, transactions, spans, and check-ins.
- Updated public self-hosting references for the `v2.6.0` release image tag.

## v2.5.0 - 2026-06-18

### Added

- Added GitHub App source repository integration so projects can connect private GitHub repositories, sync accessible repos, and resolve stack frames to source excerpts with GitHub permalinks.
- Added CODEOWNERS-aware source hints and assignment actions when resolved source files match project members.
- Added GitHub issue and pull request links on error groups, including optional GitHub issue creation when the App installation has `issues:write`.
- Added deployment tracking with `POST /api/v1/deployments`, a project Deployments page, and release-to-commit lookup so source excerpts can use the exact deployed commit.
- Added GitHub App setup documentation, OpenAPI/Postman coverage for deployment indexing, and optional `LOGISTER_GITHUB_*` environment settings for self-hosted installs.

### Changed

- Error detail pages now show deployment context, linked GitHub issues/PRs, source lookup diagnostics, and GitHub-backed source excerpts when repository access is configured.
- Ingested events can carry repository, branch, and commit SHA metadata, and Logister can opportunistically index deployment records from telemetry that includes release and commit data.
- Updated public self-hosting references for the `v2.5.0` release image tag.

### Upgrade Notes

- Run the Rails database migrations before starting the new version; this release adds tables for GitHub App installations, synced repositories, source repository mappings, external links, and deployments.
- GitHub source integration is optional. Self-hosted operators who want private source excerpts or GitHub issue creation should configure their own GitHub App with the new `LOGISTER_GITHUB_APP_ID`, `LOGISTER_GITHUB_APP_PRIVATE_KEY`, `LOGISTER_GITHUB_WEBHOOK_SECRET`, and install URL/slug settings.

## v2.4.1 - 2026-06-16

### Added

- Added Rails cache-backed rate limiting for Devise sign-in, sign-up, password reset, and confirmation resend submissions, using source IP and hashed normalized email identities.
- Added an authentication rate-limiting runbook and agent guidance so future Devise throttles keep the same cache, callback ordering, identity hashing, failure behavior, and request-spec coverage.

### Changed

- Updated public self-hosting references for the `v2.4.1` release image tag.

## v2.4.0 - 2026-06-14

### Added

- Added PostgreSQL range partitioning for `ingest_events`, including shadow-table setup, monthly partitions, mirror triggers, batched backfill, cutover preflight checks, validation tasks, and post-cutover constraint validation.
- Added future partition maintenance so operators can create upcoming monthly partitions before new telemetry arrives.

### Changed

- Updated dashboard, project, inbox, event-detail, retention, and ClickHouse handoff paths to carry partition-aware event references and keep UI queries bounded by the new partition structure.
- Optimized recent dashboard and project summary loading to favor recent indexed scopes instead of all-time event scans.
- Updated public self-hosting references for the `v2.4.0` release image tag.

### Fixed

- Removed Brakeman-flagged dynamic SQL from the partitioning migration helpers while preserving backfill and validation behavior.

## v2.3.0 - 2026-05-24

### Added

- Added a guided project creation integration picker with package-manager choices for Ruby, .NET, Python, JavaScript / TypeScript, CFML, and advanced Manual / HTTP API setup.
- Added mobile-friendly scroll regions and responsive authenticated page adjustments so wide tables, charts, event tabs, project settings, admin views, and project pages remain browsable on phone-sized browsers.
- Added public API and metrics documentation surfaces, including OpenAPI 3.1 YAML and a Postman collection in the repo and Cloudflare docs.

### Changed

- Rethemed public marketing and legal pages with the InvestPro-inspired public style while keeping authenticated app pages on their existing product UI.
- Split Rails layouts into public, auth, and authenticated shells with shared partials and layout-specific importmap entrypoints so public and auth pages avoid loading tour assets, app-only controllers, and ECharts.
- Updated page wizards and product tours so non-overview pages focus on page-specific functionality instead of repeating global header and navigation highlights.
- Updated public self-hosting references for the `v2.3.0` release image tag.

### Fixed

- Fixed integration card copy and layout regressions, plus small-screen overflow in project event detail and analytics surfaces.

## v2.2.0 - 2026-05-23

### Added

- Added Redis-backed rate limiting for public ingestion APIs, covering `POST /api/v1/ingest_events` and `POST /api/v1/check_ins` with `429 Too Many Requests`, `Retry-After`, `X-RateLimit-Limit`, `X-RateLimit-Remaining`, and `X-RateLimit-Reset` responses.
- Added deployment knobs for accepted public API requests, rate-limit window size, and authentication-failure throttling through `LOGISTER_PUBLIC_API_RATE_LIMIT_REQUESTS`, `LOGISTER_PUBLIC_API_RATE_LIMIT_PERIOD_SECONDS`, and `LOGISTER_PUBLIC_API_AUTH_FAILURE_RATE_LIMIT_REQUESTS`.
- Added app-admin-only project-level public API rate-limit overrides so operators listed in `LOGISTER_ADMIN_EMAILS` can tune limits for a single project without granting that control to project owners or shared project members.

### Changed

- Preloaded projects during API token authentication so project-level rate-limit overrides do not add a second project lookup on accepted ingest and check-in requests.
- Updated public self-hosting references for the `v2.2.0` release image tag.

### Fixed

- Routed the Rails app's Probo Cookie Banner API calls through a same-origin proxy to avoid browser CORS failures when the upstream banner service uses credentialed requests.

## v2.1.1 - 2026-05-23

### Changed

- Optimized high-volume inbox and Events browsing with page-specific PostgreSQL indexes for activity cursors, environment and release filters, assigned error groups, and root span duration ordering.
- Reduced inbox and dashboard page payloads by loading lightweight latest-event link data instead of full event context JSON for summary rows.
- Consolidated inbox status counts, cached empty-inbox activity checks, memoized project assignable users, and trimmed Settings page queries so common project pages fetch only rendered columns.
- Expanded development seed data to cover .NET projects, custom metrics, root and child trace spans, retention settings, notification preferences, notification deliveries, and telemetry archive history.
- Prevented development seeds from creating check-in monitors for non-check-in sample events.
- Configured Bullet in development to surface N+1 queries, unused eager loading, and counter-cache suggestions in browser console, page footer, Rails logs, and `log/bullet.log`.
- Updated public self-hosting references for the `v2.1.1` release image tag.

## v2.1.0 - 2026-05-22

### Added

- Highlighted Project Insights chart series and filter options with matching event counts so users can see which choices have data before adding them.

### Changed

- Kept Insights availability checks on cached dashboard payloads and existing indexed scopes so the clearer filter UI does not add extra browser load requests.
- Updated public self-hosting references for the `v2.1.0` release image tag.

### Fixed

- Removed Brakeman-flagged dynamic SQL from Insights availability counts while preserving indexed database queries.

## v2.0.3 - 2026-05-22

### Added

- Added cached release update checks and a dismissible navigation notification so operators can see when a newer Logister version is available.

### Changed

- Updated public self-hosting references for the `v2.0.3` release image tag.

## v2.0.2 - 2026-05-22

### Changed

- Updated public self-hosting references for the `v2.0.2` release image tag.

### Fixed

- Prevented the main dashboard explorer charts from rendering twice during Turbo cached preview visits.

## v2.0.1 - 2026-05-22

### Changed

- Grouped project Telemetry insights and Performance under a single Insights navigation menu so related analysis views are easier to discover.
- Reformatted the project Insights metric picker so each chart series shows labeled source, unit, key, and event details instead of ambiguous badges.
- Updated public self-hosting references for the `v2.0.1` release image tag.

### Fixed

- Fixed authenticated navigation logo rendering so the brand mark keeps its color and detail on dark headers.

## v2.0.0 - 2026-05-22

### Added

- Promoted the 2.0 observability surface to a stable release, covering project Insights, logs, metrics, transactions, spans, check-ins, optional ClickHouse analytics, and S3-compatible telemetry archives.
- Added stable 2.0 release distribution references for GHCR, Docker Hub, and optional Quay images tagged `v2.0.0`, `latest`, and the release commit SHA.

### Changed

- Updated the production runtime to Ruby 4.0.6 and Bundler 4.0.10.
- Pinned the production Docker base to `ruby:4.0.6-slim-bookworm` for a small, stable Debian base with the app's PostgreSQL, libvips, and jemalloc runtime packages.
- Updated self-hosting docs, Cloudflare-hosted docs, AI-readable docs, and homepage metadata so the public release surfaces point at Logister 2.0.

### Fixed

- Verified the 2.0 release candidate under Ruby 4.0.5 with the full RSpec suite and a Docker base-stage build.

## v2.0.0-beta.4 - 2026-05-22

### Changed

- Added first-class span ingestion, PostgreSQL/ClickHouse span storage, and a stacked request load breakdown chart on project Performance pages.
- Added ClickHouse schema readiness checks, idempotent schema load/status tasks, and throttled ClickHouse self-monitoring failure reports to prevent internal event storms.
- Added S3-backed telemetry archive support with compressed JSONL exports, explicit hot pruning tasks, and Redis retry cleanup tooling for stale ClickHouse jobs.
- Reduced Insights database pressure by lengthening dashboard cache windows and lowering metric/dimension catalog sample limits.
- Updated maintained Ruby, .NET, Python, and JavaScript SDK repos with span capture APIs and opt-in request/page-load span instrumentation.
- Linked the app README, static docs, in-app project setup guidance, and AI-readable docs directly to the public RubyGems, NuGet, PyPI, and npm package pages.
- Updated release readiness docs with the current SDK package versions and concrete package-manager verification links.

## v2.0.0-beta.3 - 2026-05-22

### Changed

- Optimized the Insights beta so the page shell renders before aggregate dashboard queries run and ECharts loads only when the Insights controller is active.
- Reduced Insights catalog work by sampling recent custom metric and dimension data for selector discovery while keeping selected dashboard slices served through the cached data endpoint.
- Hardened deploy-time release publishing so GitHub releases and container images are only published for a new top changelog version and skipped on repeat deploys of an already-published version.

## v2.0.0-beta.2 - 2026-05-22

### Changed

- Expanded public docs for the Insights beta with dashboard recipes, instrumentation guidance, custom attribute best practices, and ClickHouse positioning.
- Aligned AI-readable docs with the Insights beta so `llms.txt` and `llms-full.txt` explain the new project dashboard surface.
- Rebuilt the Cloudflare docs sitemap metadata for the beta docs update.

## v2.0.0-beta.1 - 2026-05-21

### Beta

- This prerelease starts the 2.0 dashboard workstream. It is intended for testing the new project Insights experience before the stable 2.0 release.

### Added

- Project Insights dashboard lab that combines Activity, Inbox, and Performance signals into a live ECharts interface.
- Custom metric catalog support so project dashboards can add or remove collected metric series, including numeric `context.value` metric averages.
- Dimension filters for client-reported custom attributes such as tenant, plan, region, or service, with matching attributes visible in the recent event stream.
- Redis-backed caching for repeated Insights dashboard slices so live refresh does not repeatedly recompute the same project/window/filter aggregates.
- ClickHouse read-query support for future high-volume dashboard panels, alongside the existing optional ClickHouse ingest path.

### Changed

- The release workflow now treats hyphenated versions such as `v2.0.0-beta.1` as GitHub prereleases and avoids publishing beta builds as `latest` container tags.

### Fixed

- Added PostgreSQL indexes for release filters, metric-message series, and JSONB custom attribute filtering used by the new Insights interface.

## v1.1.1 - 2026-05-21

### Added

- Client submission monitoring for intake failures, reported through the `logister-ruby` gem so rejected ingest and check-in submissions create sanitized Logister events instead of disappearing into server logs.
- Diagnostics for failed client submissions, including endpoint, status, request metadata, authentication source, token digest prefix, project/API key state when resolvable, payload shape, and validation errors without storing raw bearer tokens.
- Loop protection so Logister does not recursively self-report rejected client-submission monitoring events.
- Self-monitoring for ClickHouse ingest failures and the error digest scheduler, reported through `logister-ruby` logs, metrics, and check-ins.
- Optional Quay.io container image mirroring for release builds when `QUAY_USERNAME` and `QUAY_TOKEN` GitHub Actions secrets are configured.

### Changed

- Updated the Rails app to `logister-ruby` v0.2.4, which moves shared Ruby error enrichment into the gem for other Ruby/Rails apps to use.
- Broadened API intake normalization for CFML/Lucee-style uppercase `EVENT` and `CHECK_IN` envelopes and nested payload keys.
- Standardized SDK option parity around metric value/unit fields and check-in release, interval, trace ID, and request ID fields across the Ruby, .NET, Python, and JavaScript clients.

### Fixed

- CFML events from quria now render stack frames when the payload provides `exception.stacktrace` or `exception.stack_trace` instead of only `tagContext`/`tag_context`.
- Missing envelopes and invalid ingest/check-in payloads now return explicit client errors while also creating internal monitoring events for triage.

## v1.1.0 - 2026-05-10

### Added

- Root MIT License for the Logister code, giving community users clear permission to use, fork, modify, self-host, and redistribute it.
- Logister trademark and brand policy clarifying that forks and redistributed versions must replace Logister branding and must not use the Logister name, logo, wordmark, visual identity, or brand assets without permission.
- GHCR post-deploy runbook for verifying release publication, package visibility, image tags, and public image pulls after the next release deploy.
- SEO and LLM discovery plan documenting Logister's product positioning, intent-page strategy, structured data, robots, and measurement work.
- Use-case and comparison docs for self-hosted error monitoring, Sentry alternatives, Bugsnag alternatives, and Bugzilla-style app error triage.
- Runtime-focused SEO docs for Rails, Python, .NET / ASP.NET Core, JavaScript / TypeScript, and CFML error monitoring.
- Operations-focused SEO docs for Docker/GHCR self-hosting, team error assignment workflows, and Amazon SES error alert emails or digest summaries.
- Expanded `llms-full.txt` files for the app and docs domains so AI tools can read a denser product, stack, release, license, brand, and comparison context.
- SEO and LLM measurement runbook for release-time URL, sitemap, search console, AI crawler, referral, GitHub, GHCR, and SDK package checks.
- AI-readable maintainer and discovery links for release, SEO, and measurement runbooks.
- Completed SEO and LLM release maintenance checklist for keeping homepage, docs, robots, sitemaps, structured data, GitHub, GHCR, and package surfaces aligned in future releases.
- Account-wide dashboard event drilldown from explorer filters so chart slices can open the matching recent events.

### Changed

- Condensed the Cloudflare docs sidebar with accessible collapsible sections so the static docs can grow without overwhelming the navigation.
- Repositioned the homepage, About page, public docs, SEO metadata, robots rules, and `llms.txt` around Logister as a forkable, self-hosted error monitoring and bug triage alternative.
- Updated self-hosting and AI-readable release references for the next `v1.1.0` Docker image published to GitHub Container Registry.
- Expanded public project documentation so self-hosters understand the supported release distribution path, permissive code license, and separate Logister brand policy.
- Standardized the public product definition around open source, self-hosted error monitoring and bug triage for teams evaluating forkable alternatives to Bugsnag, Sentry, and Bugzilla-style workflows.
- Added the public `llms.txt` and `llms-full.txt` files to the app sitemap so AI-readable product context is easier to discover.

## v1.0.0 - 2026-05-10

### Added

- First stable self-hosted Logister release, packaging the current Rails 8 app, PostgreSQL, Redis, Sidekiq, Fly deployment, and Cloudflare Pages docs path as the supported operating model.
- Cross-app dashboard explorer powered by server-side aggregate endpoints, Stimulus, and vendored ECharts through the Rails asset pipeline.
- Team assignment for grouped errors, including assignee chips, assign-to-me actions, dashboard shortcuts, project workload counts, and inbox filters for everyone, assigned-to-me, unassigned, or a teammate.
- Project lifecycle controls for archive, restore, and delete flows, with archived projects kept accessible from archived/all views.
- Project error email notifications through SMTP/Amazon SES, including first-occurrence alerts and daily or weekly digest preferences.
- Runtime-aware event detail views for Ruby, .NET, Python, JavaScript/TypeScript, and CFML, including prominent request method and URL/path context when events provide it.
- Static public docs, repo docs, `llms.txt`, and a dedicated 1.0 release plan that describe the shipped product and self-hosting path.

### Changed

- Reworked the dashboard, project overview, inbox, error detail, and top navigation around active projects, assigned work, project signals, and efficient drill-downs.
- Moved larger debugging payloads into fixed-height, scrollable panes so long traces and context blocks are easier to consume.
- Reduced dashboard, project, and inbox data fan-out with bounded Rails aggregates, Redis-backed cache windows, and server-side chart/filter endpoints.
- Archived projects now disappear from active dashboards, active project lists, and the top navigation, and archiving revokes active API tokens.
- Expanded the self-hosting environment sample and deployment docs so operators can map each supported Rails, PostgreSQL, Redis, Sidekiq, SES, ClickHouse, Turnstile, analytics, and Cloudflare docs setting to the provider value they need.
- Documented Docker self-hosting options for running the production image with separate web and worker containers, managed services, or a single-host Compose-style stack with optional ClickHouse.
- Added GitHub Container Registry publishing for release images, including version, latest, and short-SHA tags after CI, Fly deploy, and Fly health checks pass.
- Release automation now treats the top changelog entry as the GitHub Release body after CI, CodeQL, Fly deploy, and Fly health checks pass.

### Fixed

- Added and verified database indexes for high-volume dashboard, projects, inbox, assignment, notification, and search paths.
- Hardened dashboard explorer filtering and JSON rendering to satisfy CI security checks while keeping self-hosted installs free of checked-in secrets.
- Fixed dashboard chart rendering issues caused by stale assets, sparse timeline buckets, and Stimulus state collisions.
- Tightened docs, testing, and architecture notes so self-hosters and contributors can understand the current app surface without relying on tribal knowledge.

## v0.1.8 - 2026-05-10

### Added

- Cross-app dashboard explorer powered by server-side aggregate endpoints, Stimulus, and vendored ECharts through the Rails asset pipeline.
- Interactive Event mix filtering for the Needs attention feed, so users can switch between open errors and recent log, metric, transaction, or check-in context without leaving the dashboard.
- Error assignment controls for project users, including assignee chips, assign-to-me actions, dashboard shortcuts, project workload counts, and inbox filters for everyone, assigned-to-me, unassigned, or a teammate.
- Project archiving and restoring from project settings, keeping historical data available while hiding archived apps from active dashboard and project views.
- A Logister-styled reset-password form that matches the sign-in, sign-up, forgot-password, and confirmation pages.

### Changed

- Reworked the dashboard layout so high-priority attention items, event mix, explorer slice totals, and project signals each have clearer space and mobile-friendly behavior.
- Moved project counts into a bottom Project overview row beside Projects at a glance, tying the counts to the project shortcuts instead of crowding the top of the page.
- Reduced dashboard data fan-out by serving chart data from bounded Rails aggregates and keeping client-side chart behavior focused on rendering and filtering.
- Archived projects now disable existing API tokens and block new token creation until the project is restored.

### Fixed

- Added dashboard, project, and inbox database indexes for large event volumes, including inbox stage search, and removed expensive cache-version scans from dashboard/project overview loads.
- Fixed dashboard chart rendering issues caused by stale assets, sparse timeline buckets, and Stimulus state collisions.
- Hardened dashboard explorer filtering and JSON rendering to satisfy CI security checks while keeping self-hosted installs free of checked-in secrets.

## v0.1.7 - 2026-05-10

### Added

- Project error email notifications through Amazon SES, including first-occurrence alerts and daily or weekly digest preferences per project.
- Branded HTML and plain-text error emails with project, environment, release, occurrence, and triage links for self-hosted installs.
- Product, self-hosting, and privacy documentation updates that cover the current deployment and notification setup.

### Changed

- Redesigned the dashboard overview around account-wide reliability signals, recent activity, event mix, monitor health, and compact project links.
- Tightened the dashboard and project inbox headers with compact status strips for faster scanning across apps and within one app.
- Added a compact projects-page overview and optimized dashboard, project, and inbox aggregation for larger event volumes.
- Switched outbound email configuration away from the old SendGrid-specific adapter and onto standard Rails SMTP settings for SES-backed delivery.
- Consolidated CI, release, and Fly deploy checks so successful production deploys publish the newest changelog entry as the latest GitHub release.

### Fixed

- Hardened Fly deploys around release commands, worker sizing, health checks, and serialized machine updates.
- Added high-volume dashboard and inbox indexes, including Redis-friendly cache-version indexes and trigram search indexes for error-group lookup.
- Adjusted CI gating so deploys wait for the required app checks and GitHub's default CodeQL setup before publishing a release.

## v0.1.6 - 2026-05-01

### Added

- .NET-specific event collection support for `logister-dotnet`, including richer exception, request, route, status code, and optional cookie context.
- .NET exception detail views that mirror the familiar ASP.NET developer exception layout with stack, query, cookie, header, and routing sections.
- Streamline Freehand icon assets in the Rails asset pipeline for consistent project, navigation, and action icons.

### Changed

- Refined the error inbox into a more compact, scannable layout with horizontal filters, denser rows, secondary metadata rows, and tooltip-backed details.
- Updated project cards and the dashboard to make project headers and error counts easier to scan and navigate.
- Simplified project creation by removing the manual slug field and generating slugs automatically from project names.

### Fixed

- Required CI and CodeQL checks to pass before Fly deploys run from `main`.
- Fixed Fly production builds so Streamline icon generation has its Node dependencies during asset precompile without shipping `node_modules` in the runtime image.

## v0.1.5 - 2026-04-22

### Added

- Python-specific event rendering for richer exception details, runtime metadata, chained exceptions, and Python log events.
- JavaScript-specific event rendering for chained exception details and dedicated JavaScript log event views.
- Activity-list summaries for Python and JavaScript log events so logger metadata is visible before opening an event.
- Additional helper and request spec coverage around Python and JavaScript event presentation logic.

### Changed

- Expanded project integration guidance for Python and JavaScript to cover Python logging capture and JavaScript console capture.
- Updated Cloudflare-hosted docs and in-app docs copy so Python and JavaScript guides reflect the current SDK capabilities and audience-specific positioning.
- Improved product wording for Python and JavaScript setup flows so each language guide speaks to its primary runtime patterns.

### Fixed

- Closed the gap where Python and JavaScript log events were shown in generic event views instead of language-aware detail panels.

## v0.1.4 - 2026-04-21

### Added

- JavaScript / TypeScript project integration type for apps using the `logister-js` package.
- JavaScript integration guidance in project settings, activity, performance, and monitor flows.
- Public JavaScript integration docs under `docs.logister.org/integrations/javascript/`.

### Changed

- Updated project integration helpers and labels so `logister-js` projects link to the right external documentation.
- Expanded the static docs and SDK README content so `logister-js` clearly links back to the main Logister app and self-hosted backend.

### Fixed

- Closed the docs gap where JavaScript projects could be selected in the app without a matching public integration guide.

## v0.1.3 - 2026-04-21

### Added

- Standalone static documentation site under `cloudflare-docs/` for hosting on Cloudflare Pages.
- Cloudflare Pages deployment workflow plus repo configuration for automatic docs publishes from `main`.
- Static docs SEO assets including page-level canonical metadata, `robots.txt`, and a dedicated docs sitemap.
- Shared app helper for linking to the external `docs.logister.org` site from Rails views and project integration surfaces.

### Changed

- Moved the public product and integration docs out of the Rails app and made `docs.logister.org` the canonical docs host.
- Updated in-app docs links to open the external docs site in a new tab so users keep their place in the Logister app.
- Shifted GitHub-facing documentation to point at the hosted docs site instead of duplicating setup content in repo markdown.
- Limited the app sitemap to Rails-hosted marketing/legal pages and left docs discovery to the static docs sitemap.

### Fixed

- Legacy `/docs` Rails routes now issue permanent redirects to the Cloudflare-hosted docs pages for SEO continuity.
- Removed the duplicate Rails docs implementation so the app no longer has two competing sources of documentation truth.
- Tightened docs migration coverage around external links, redirects, and canonical docs URLs.

## v0.1.2 - 2026-04-21

### Added

- Project integration types with support for both `Ruby gem` and `CFML` project setup flows.
- Public documentation section under `/docs` with guides for getting started, self-hosting, HTTP API usage, and Ruby/CFML integrations.
- CFML-focused exception rendering with support for structured `tagContext`, exception detail fields, and request/CGI metadata.
- Docs helper and request coverage for public docs pages, layout assets, section anchors, and copy-enabled code blocks.
- Release configuration in `config/release.yml` and GitHub release publishing on successful Fly deploys.

### Changed

- Split project guidance across dedicated subpages so settings, activity, monitors, and performance pages can link to the right integration docs.
- Updated the docs layout to use the app’s shared asset-loading helpers and standard Hotwire/importmap boot path.
- Refined docs content into a more consistent guide format with overview, setup flow, verification, and next-step sections.
- Simplified the docs top navigation so the left sidebar is the primary documentation navigation surface.
- Limited Fly runtime boot to process startup and left database setup to the Fly release phase.

### Fixed

- API key creation and revocation now return users to project settings so one-time tokens are visible when generated.
- Project sharing redirects now return to settings instead of dropping users back into the inbox.
- Docs asset loading in development now respects the Propshaft/Tailwind setup instead of relying on stale precompiled CSS.
- Resolved docs helper lint issues and tightened request specs around docs layout assets and Turbo metadata.

## v0.1.1 - 2026-04-17

### Added

- Public `CHANGELOG.md` tracking for future open source releases.
- Focused specs for JSON-LD escaping, API key token generation, and ClickHouse client health caching.
- New database migrations covering operational timestamp indexes.

### Changed

- Renamed the repo release log to the more standard open source `CHANGELOG.md` format.
- Extracted ingest event context helpers into a dedicated concern to keep the model leaner.
- Refined dashboard, project, and release aggregation helpers for clearer count and query behavior.
- Made the API key token prefix configurable with `LOGISTER_API_KEY_PREFIX`.
- Refactored the ClickHouse HTTP transport into an explicit connection helper.

### Fixed

- Escaped JSON-LD output safely in the application layout helper path.
- Reduced repeated per-release aggregation work when building project release cards.
- Cached ClickHouse health probes to avoid repeated synchronous checks.
- Reduced static analyzer noise around synchronous ClickHouse transport and inline token generation.

## v0.1.0 - 2026-04-17

### Added

- Public changelog tracking for the repository.
- Timestamp indexes for API keys, check-in monitors, error groups, and user auth lifecycle fields.

### Changed

- Extracted ingest event context helpers into a dedicated concern to keep the model smaller and easier to maintain.
- Refined dashboard and release aggregation count helpers to keep summary queries straightforward and consistent.
- Made the API key token prefix configurable with `LOGISTER_API_KEY_PREFIX`.
- Cached ClickHouse health probes briefly to reduce repeated synchronous network checks.

### Fixed

- Escaped JSON-LD output safely in the application layout helper path.
- Reduced repeated per-release aggregation work when building project release cards.

## Template

Copy this block for the next release and place it above older entries.

```md
## v0.1.1 - 2026-04-18

### Added

- Short summary of new features.

### Changed

- Short summary of behavior or internal changes.

### Fixed

- Short summary of bug fixes.
```
