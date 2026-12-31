# Logister

Logister is an open-source, self-hosted error monitoring and bug-triage app. It collects errors, logs, metrics, transactions, spans, and scheduled-job check-ins, then gives your team one inbox for investigation and ownership.

Use this repository to run Logister on your own infrastructure, contribute to the Rails app, or build a branded fork. It contains the web UI, ingest API, background jobs, project and API-key management, deployment configuration, and container build. The public `logister.org` instance is secondary to the self-hosted product.

## Choose your path

| You want to… | Start here |
|---|---|
| Run Logister in production | [Self-host quickstart](#self-host-quickstart) |
| Size Redis, workers, and database pools | [Redis and worker operations](docs/redis-worker-operations.md) |
| Send telemetry from an app | [Integrating apps with Logister](#integrating-apps-with-logister) |
| Test the ingest API directly | [Send your first event](#send-your-first-event) |
| Work on Logister itself | [Running the app locally](#running-the-app-locally) |
| Read the complete operator guide | [Logister documentation](https://logister.org/docs/) |

## Table Of Contents

- [Choose your path](#choose-your-path)
- [What this repo is for](#what-this-repo-is-for)
- [Public docs](#public-docs)
- [Product functionality](#product-functionality)
- [Self-hosted runtime](#self-hosted-runtime)
- [Self-host quickstart](#self-host-quickstart)
- [Send your first event](#send-your-first-event)
- [Integrating apps with Logister](#integrating-apps-with-logister)
- [Metrics reference](#metrics-reference)
- [Running the app locally](#running-the-app-locally)
- [Local development nuances](#local-development-nuances)
- [License](#license)
- [Brand and trademark](#brand-and-trademark)
- [Project documentation](#project-documentation)
- [Source and related repos](#source-and-related-repos)

## What this repo is for

This repository is the Logister server and web app. It includes:

- user authentication and project management
- project API keys
- event ingestion over HTTP
- cross-app dashboard overview with server-backed explorer charts
- inbox and error-group triage UI with team assignment
- issue ownership alongside application error monitoring
- monitor/check-in visibility
- project lifecycle controls for active, archived, restored, and deleted projects
- project email notifications for first occurrences and daily or weekly digests
- optional ClickHouse-backed event/span analytics
- optional S3-compatible archive exports for older hot telemetry
- release versions published as GitHub Releases and Docker images in GitHub Container Registry and Docker Hub

If you only need to instrument an application, install the matching SDK instead of adding this Rails app as a dependency:

- Ruby package for Ruby apps and Rails services: https://github.com/taimoorq/logister-ruby and https://rubygems.org/gems/logister-ruby
- Python package for FastAPI, Django, Flask, Celery, workers, and Python logging: https://github.com/taimoorq/logister-python and https://pypi.org/project/logister-python/
- JavaScript package for Node, TypeScript, Express, workers, and console capture: https://github.com/taimoorq/logister-js and https://www.npmjs.com/package/logister-js
- .NET package for .NET 8+ apps, ASP.NET Core services, workers, and C# services: https://github.com/taimoorq/logister-dotnet, https://www.nuget.org/packages/Logister, and https://www.nuget.org/packages/Logister.AspNetCore
- Android package for Kotlin and Java Android apps: https://github.com/taimoorq/logister-android and https://central.sonatype.com/artifact/org.logister/logister-android
- iOS package for Swift apps through Swift Package Manager: https://github.com/taimoorq/logister-ios.git
- CLI for reading project telemetry from a terminal or coding agent: https://github.com/taimoorq/logister-cli

### CLI API 3.5 rollout

The read-only CLI API exposes projects, summaries, events, logs, issues, traces, monitors, deployments, Insights, metrics, and safe session diagnostics through user-scoped CLI access tokens. PostgreSQL remains authoritative for authorization and durable records. Trace and Insights analytics use the coverage-aware ClickHouse read router and fall back to PostgreSQL when ClickHouse is disabled, incomplete, or unavailable.

Deploy API 3.5 with the five new discovery flags set to `false`: `LOGISTER_CLI_FEATURE_TRACES`, `LOGISTER_CLI_FEATURE_MONITORS`, `LOGISTER_CLI_FEATURE_DEPLOYMENTS`, `LOGISTER_CLI_FEATURE_INSIGHTS`, and `LOGISTER_CLI_FEATURE_METRICS`. Keep `LOGISTER_CLI_RECOMMENDED_VERSION=0.1.2` until the immutable CLI `v1.0.0` artifact is verified in npm, GitHub Releases, Homebrew, and Scoop. Then enable the flags and advertise `1.0.0` without another app deploy. Unknown flag values fail closed.

Authenticated CLI reads default to 600 requests per 60 seconds per token through `LOGISTER_CLI_READ_RATE_LIMIT_REQUESTS` and `LOGISTER_CLI_READ_RATE_LIMIT_PERIOD_SECONDS`. Invalid bearer credentials are separately capped at 1,200 attempts per source IP and window, before token lookup, through `LOGISTER_CLI_PRE_AUTH_RATE_LIMIT_REQUESTS`. Rate-limit state uses the configured rate-limit Redis role and stores only hashed source/token identities. If Redis is unavailable, each web process keeps enforcing limits from a bounded in-memory fallback; if that also fails, requests are rejected with `429` and `Retry-After` rather than left unlimited.

Every authenticated CLI response is also built under a request-wide PostgreSQL statement timeout. `LOGISTER_CLI_POSTGRES_STATEMENT_TIMEOUT_MS` defaults to `15000` and accepts `100` through `120000`; invalid configuration falls back to the default. A timed-out query returns a sanitized `503` with code `query_timeout`, never the database error or SQL. Clients should narrow the requested time range or filters before retrying. PostgreSQL fallback analytics additionally report `partial` and `fallback_coverage` when the requested range begins before retained PostgreSQL data.

## Public docs

Canonical setup and integration docs live on `logister.org/docs`, with self-hosting treated as the primary deployment path.

### Start here

- Overview: https://logister.org/docs/
- Getting started: https://logister.org/docs/getting-started/
- Product guide: https://logister.org/docs/product/
- Metrics reference: https://logister.org/docs/metrics/
- Use cases and comparisons: https://logister.org/docs/use-cases/
- Rails error monitoring: https://logister.org/docs/use-cases/rails-error-monitoring/
- Python error monitoring: https://logister.org/docs/use-cases/python-error-monitoring/
- .NET / ASP.NET Core error monitoring: https://logister.org/docs/use-cases/dotnet-error-monitoring/
- JavaScript / TypeScript error monitoring: https://logister.org/docs/use-cases/javascript-error-monitoring/
- ColdFusion / CFML error monitoring: https://logister.org/docs/use-cases/cfml-error-monitoring/
- Docker registry self-hosting: https://logister.org/docs/use-cases/docker-ghcr-self-hosting/
- Error assignment and team triage: https://logister.org/docs/use-cases/error-assignment-team-triage/
- Amazon SES error alert emails and digests: https://logister.org/docs/use-cases/amazon-ses-error-alerts/
- Self-hosting: https://logister.org/docs/self-hosting/

### Operations

- Local development: https://logister.org/docs/local-development/
- Deployment config: https://logister.org/docs/deployment/
- ClickHouse: https://logister.org/docs/clickhouse/
- HTTP API: https://logister.org/docs/http-api/
- API reference and Swagger UI: https://logister.org/docs/api-reference/
- OpenAPI YAML: https://logister.org/docs/openapi.yaml
- Postman collection: https://logister.org/docs/postman/logister-api.postman_collection.json

### Integrations

- Ruby integration: https://logister.org/docs/integrations/ruby/
- .NET integration: https://logister.org/docs/integrations/dotnet/
- Python integration: https://logister.org/docs/integrations/python/
- JavaScript integration: https://logister.org/docs/integrations/javascript/
- Android integration: https://logister.org/docs/integrations/android/
- iOS integration: https://logister.org/docs/integrations/ios/
- CFML integration: https://logister.org/docs/integrations/cfml/

When changing setup, deployment, or integration guidance, update the public docs first and keep this README focused on repository orientation.

## Product functionality

Use the product guide when you want the user-facing map of what Logister helps teams do:

- https://logister.org/docs/product/

At a high level, Logister helps teams run their own observability hub, connect services, scan cross-app dashboard signals, triage and assign grouped errors, inspect event context and related logs, review metrics/logs/transactions/spans/check-ins, watch scheduled work, understand performance and release health, archive retired services without losing history, and share project visibility with teammates.

## Self-hosted runtime

Logister runs as a Rails app with this baseline infrastructure:

- Web/API: Ruby on Rails with Puma/Thruster
- Primary database: PostgreSQL
- Cache, rate-limit, and job queue backends: Redis, with optional role isolation
- Background processing: Sidekiq worker process
- Optional analytics store: ClickHouse
- Optional cold archive storage: Amazon S3 or an S3-compatible object store through Active Storage
- Optional bot protection: Cloudflare Turnstile
- Optional transactional email: Amazon SES
- Optional consent-gated analytics: Google Analytics or Cloudflare Web Analytics
- Supported deployment shapes: Fly, Kamal, Docker image, or a Docker Compose-style single-host stack

Use the optional services only when you need them. A practical first production install is one web process, one Sidekiq worker, PostgreSQL, Redis, SMTP if users need email, and HTTPS termination through your platform, proxy, or load balancer.

## Self-host quickstart

This is the shortest production path. Use the [self-hosting guide](https://logister.org/docs/self-hosting/) for provider-specific deployment details.

1. Provision required services.
   - PostgreSQL for app data and hot telemetry.
   - Redis for Rails cache and Sidekiq jobs.
   - A host that can run one web container and one worker container.

2. Choose an app image.

   ```bash
   docker pull ghcr.io/taimoorq/logister:latest
   # Docker Hub mirror
   docker pull docker.io/taimoorq/logister:latest
   ```

   For reproducible deploys, replace `latest` with a version from [GitHub Releases](https://github.com/taimoorq/logister/releases).

3. Create production config from the sample.

   ```bash
   cp .env.sample .env.production
   ```

4. Set the required production values in your host or secret manager.

   | Variable | What to set |
   |----------|-------------|
   | `RAILS_ENV` | `production` |
   | `RAILS_MASTER_KEY` | Rails credentials key for this deployment |
   | `DATABASE_URL` | PostgreSQL runtime URL |
   | `LOGISTER_SETUP_TOKEN` | Long random value used once at `/setup`, then removed |

   After the first administrator is created, the first-run setup checks the public address, Redis, and the workers. Configure release checks and optional services under **Instance settings** or with the equivalent environment variables. Public ingestion endpoints are rate limited by default. A coarse 12,000-attempt-per-minute source-IP guard runs before credential lookup. `POST /api/v1/ingest_events` and `POST /api/v1/check_ins` then accept 1,200 requests per minute per API token per endpoint, while missing, invalid, revoked, or archived-project tokens are counted separately and capped at 120 confirmed authentication failures per minute per source IP. Self-hosters can tune those defaults with `LOGISTER_PUBLIC_API_PRE_AUTH_RATE_LIMIT_REQUESTS`, `LOGISTER_PUBLIC_API_RATE_LIMIT_REQUESTS`, `LOGISTER_PUBLIC_API_RATE_LIMIT_PERIOD_SECONDS`, and `LOGISTER_PUBLIC_API_AUTH_FAILURE_RATE_LIMIT_REQUESTS`. Database-backed app administrators and optional break-glass admins from `LOGISTER_ADMIN_EMAILS` can also set a limit for one project under **Project settings → Rate limits**.

   Public auth forms are also rate limited by default. Devise sign-in, sign-up, password reset, and confirmation resend submissions use Rails cache-backed IP and hashed-email limits and return `429 Too Many Requests` with `Retry-After` when exceeded. See [Authentication Rate Limiting](docs/auth-rate-limiting.md) for the current limits and implementation rules.

   Keep real values in your deploy provider, Docker secrets, Fly secrets, Kamal secrets, or another secret manager. Do not commit a filled-in `.env.production`.

5. Prepare the database before the web process receives traffic.

   ```bash
   ./bin/release
   ```

   If your provider gives separate pooled and direct PostgreSQL URLs, set `DATABASE_URL` to the runtime URL and `DATABASE_MIGRATION_URL` to the direct migration URL.

6. Run the two required processes from the same image.

   ```bash
   # Web process
   ./bin/thrust ./bin/rails server

   # Worker process
   bundle exec sidekiq -C config/sidekiq.yml
   ```

7. Add optional services after the baseline works.

   | Optional service | Enable when |
   |------------------|-------------|
   | SMTP / Amazon SES | Users need confirmation, password reset, alerts, or digests |
   | ClickHouse | PostgreSQL-only analytics is not enough for your event volume |
   | S3-compatible storage | You want archive exports before pruning older hot telemetry |
   | Cloudflare Turnstile | Public auth forms need bot protection |
   | Consent-gated analytics | Public product pages need traffic analytics |

8. Verify the install.

   ```text
   /up responds
   Web sign-in works
   Sidekiq starts without Redis errors
   Project creation works
   API key generation works
   A test event appears in the project inbox
   ```

After the baseline is deployed, the first-use flow is:

1. Create a project in Logister.
2. Generate an API key for that project.
3. Connect an app using one of the supported integrations or direct HTTP ingestion.
4. Verify errors appear in the inbox and non-error telemetry appears in activity, performance, or monitors.

## Send your first event

Create a project, generate a project API key under **Project settings → API keys**, and keep the key in your shell rather than the command itself:

```bash
export LOGISTER_URL="https://logister.example.com"
export LOGISTER_API_KEY="<project-api-key>"

curl --fail-with-body --request POST \
  "$LOGISTER_URL/api/v1/ingest_events" \
  --header "Authorization: Bearer $LOGISTER_API_KEY" \
  --header "Content-Type: application/json" \
  --data '{
    "event": {
      "event_type": "error",
      "level": "error",
      "message": "README test error",
      "fingerprint": "readme-test-error",
      "context": {
        "environment": "development",
        "service": "example-api"
      }
    }
  }'
```

A working server returns HTTP `201` with `"status":"accepted"`. Open the project inbox and confirm that **README test error** appears. A single JSON request is capped at 2 MiB before Rails parses it, then its event is checked against narrower per-envelope field, nesting, and 1 MiB normalized-size limits. A `401` response usually means the project key is missing, invalid, revoked, or belongs to an archived project; see the [troubleshooting guide](https://logister.org/docs/troubleshooting/).

High-volume clients can send up to 100 of the same event envelopes as gzip NDJSON
to `POST /api/v1/ingest_events/batch`. Each line must be shaped as
`{"event":{...}}`; both the line and `event` value must be JSON objects, and every
event must carry a nonblank UUID in `uuid` or `event_id`. Logister commits
the batch's new rows and durable projection intents atomically, returns per-envelope
results with HTTP `202`, and safely recognizes a whole-batch retry. See the
[OpenAPI contract](docs/openapi.yaml) for byte, nesting, and validation limits.

## Integrating apps with Logister

Use the guide that matches the app you want to connect:

| Integration | Best for | Package / path |
|----------|-------------|-------------|
| Ruby | Rails and Ruby apps | `logister-ruby` on RubyGems: https://rubygems.org/gems/logister-ruby + https://logister.org/docs/integrations/ruby/ |
| .NET / ASP.NET Core | .NET 8+ apps, ASP.NET Core services, workers, and C# services | NuGet packages `Logister` and `Logister.AspNetCore`: https://www.nuget.org/packages/Logister + https://www.nuget.org/packages/Logister.AspNetCore + https://logister.org/docs/integrations/dotnet/ |
| Python | FastAPI, Django, Flask, Celery, Python services, and native Python logging capture | `logister-python` on PyPI: https://pypi.org/project/logister-python/ + https://logister.org/docs/integrations/python/ |
| JavaScript / TypeScript | JavaScript and TypeScript services with optional Express middleware and console capture | `logister-js` on npm: https://www.npmjs.com/package/logister-js + https://logister.org/docs/integrations/javascript/ |
| Android | Kotlin and Java Android apps | `org.logister:logister-android` on Maven Central: https://central.sonatype.com/artifact/org.logister/logister-android + https://logister.org/docs/integrations/android/ |
| iOS | Swift iOS apps | `Logister` through Swift Package Manager: https://github.com/taimoorq/logister-ios.git + https://logister.org/docs/integrations/ios/ |
| CFML | Lucee and Adobe ColdFusion | direct HTTP ingestion + https://logister.org/docs/integrations/cfml/ |
| Manual / HTTP API | Custom clients, scripts, workers, and unsupported runtimes | https://logister.org/docs/http-api/ + https://logister.org/docs/api-reference/ |

All first-party add-ons send the same core telemetry families into the main app so the inbox, activity, performance, Insights, and monitor views stay consistent across languages. Maintained SDKs can send source context (`repository`, `commit_sha`, and `branch`) on events. JavaScript, Python, .NET, and Ruby also expose deployment-record helpers; Android and iOS attach source context in-app and expect CI/CD to POST deployment records to `/api/v1/deployments`.

Mobile add-ons use the same ingest envelope with platform-specific setup:

| Platform | Package manager | Package / URL | Docs |
|----------|-------------|-------------|-------------|
| Android | Maven Central / Gradle | `org.logister:logister-android:0.7.0` | https://logister.org/docs/integrations/android/ |
| iOS | Swift Package Manager | `https://github.com/taimoorq/logister-ios.git` with product `Logister` | https://logister.org/docs/integrations/ios/ |

The public HTTP APIs return `429 Too Many Requests` with `Retry-After`, `X-RateLimit-Limit`, `X-RateLimit-Remaining`, and `X-RateLimit-Reset` headers when a project token exceeds the default 1,200 submissions per minute per endpoint. A batch counts every envelope, not just one HTTP request. Only app admins, not project owners or shared project members, can set project-level overrides.

The machine-readable API contract lives in [docs/openapi.yaml](docs/openapi.yaml), and the ready-to-import Postman collection lives in [docs/postman/logister-api.postman_collection.json](docs/postman/logister-api.postman_collection.json). The Cloudflare docs build copies both artifacts to the public docs URL.

| Capability | Ruby | .NET | Python | JavaScript / TypeScript | CFML / HTTP |
|----------|----------|----------|----------|----------|----------|
| Errors | Automatic Rails/manual Ruby errors | ASP.NET Core middleware and manual exceptions | FastAPI, Django, Flask, Celery, logging exceptions, manual exceptions | Express middleware, console error capture, manual exceptions | `Application.cfc.onError()` or direct error payloads |
| Logs | `Logister.report_log` / messages | `CaptureMessageAsync` | Python `logging` integration and manual messages | `instrumentConsole()` and manual messages | Direct `log` events |
| Metrics | Numeric metrics with value/unit context and DB timing options | `CaptureMetricAsync` | `capture_metric` with value, unit, level, and fingerprint | `captureMetric` | Direct `metric` events |
| Transactions | Rails/request or manual transactions | ASP.NET Core request transactions and manual transactions | Framework request/task timing and manual transactions | Express/request, browser, job, and manual transactions | Direct request/job transaction events |
| Spans | Manual spans and opt-in Rails request spans | Manual spans and opt-in ASP.NET Core request spans | Manual spans and opt-in FastAPI/Django/Flask request spans | Manual spans, Express request spans, and browser page/resource spans | Direct root and child span events |
| Check-ins | Cron, scheduler, and worker check-ins | Worker and scheduled-task check-ins | Celery and manual check-ins | Job/script check-ins | Direct monitor check-ins |

## Metrics reference

Logister collects errors, logs, metrics, transactions, spans, and check-ins, then derives chartable Insights metrics from those signals. The full reference lives in [docs/metrics-reference.md](docs/metrics-reference.md) and covers:

- the raw telemetry families and the fields Logister reads from each one
- built-in Insights series such as `events.total`, `errors.count`, `transactions.p95`, `db.query.avg`, and `db.query.p95`
- custom metric series using `metric:<name>` counts and `metric_value:<name>` averages from numeric `context.value`
- span and transaction timing segments for app, database, render, HTTP, cache, queue, resource, and other work
- filter dimensions such as environment, release, and safe custom context attributes

## Running the app locally

Use this when you are working on the app itself. For a production deployment, use the self-host quickstart above instead.

Prerequisites:

- Ruby `4.1.0`
- PostgreSQL
- Redis for production-like cache and job behavior
- Node/npm for npm-backed assets

The shortest local boot path is:

```bash
cp .env.sample .env
npm ci
bundle install
bin/rails db:prepare
bin/dev
```

Run a worker in a second terminal when you need background jobs:

```bash
bundle exec sidekiq -C config/sidekiq.yml
```

Use Docker-backed local infrastructure when you do not already have PostgreSQL, Redis, or ClickHouse available:

```bash
docker compose --profile docker-db up -d
bin/rails db:prepare
```

The repo uses `.env.sample` as the example environment file. For self-hosted production installs, copy the entries you need into your deploy provider's secret/config store rather than committing a filled-in `.env` file. The public deployment guide explains the full environment reference:

- https://logister.org/docs/deployment/#env-reference

For a fresh install, the pre-UI minimum is the Rails web process, PostgreSQL, `RAILS_MASTER_KEY`, `DATABASE_URL`, and a long random `LOGISTER_SETUP_TOKEN`. Open `/setup` to create the first confirmed administrator, remove the one-time token, then finish the two setup steps: the public address, and Redis with at least one worker. **Instance settings** holds everything else, one page per subject: SMTP email, ClickHouse, S3-compatible archives, GitHub App access, sign-up and Turnstile, public analytics, and self-monitoring. Nonblank environment variables override encrypted values saved in the UI; the page names the variable in control without rendering secrets.

After CI validates a version-changing `main` commit, the release workflow builds one canonical image, verifies its public GHCR and Docker Hub mirrors, deploys that exact digest to Fly, and checks the public runtime identity. The production `Dockerfile` still lets you build locally, but self-hosters can usually pull the versioned image:

- `ghcr.io/taimoorq/logister:<version>`
- `ghcr.io/taimoorq/logister:latest`
- `ghcr.io/taimoorq/logister:<short-sha>`
- `docker.io/taimoorq/logister:<version>`
- `docker.io/taimoorq/logister:latest`
- `docker.io/taimoorq/logister:<short-sha>`

The release workflow also supports an optional Quay.io mirror. Add `QUAY_USERNAME` and `QUAY_TOKEN` as GitHub Actions secrets to publish `quay.io/<namespace>/logister` with the same version, `latest`, and short-SHA tags. If the Quay login is a robot account such as `namespace+robot`, the workflow derives the image namespace automatically; set `QUAY_NAMESPACE` to override it.

The self-hosting guide includes a Docker option for either managed PostgreSQL/Redis or a single-host Compose-style stack with optional ClickHouse:

- https://logister.org/docs/self-hosting/#docker

## Local development nuances

A few things are worth knowing before you start changing the app locally:

- `bin/dev` is the normal local entrypoint. It runs the Rails app and watches Tailwind assets.
- The app UI is server-rendered Rails 8 with Hotwire, Turbo, Stimulus, Propshaft, importmap, and Tailwind. Keep new interactive behavior on that path unless there is a strong product reason to do otherwise.
- For frontend behavior conventions, use [docs/stimulus-turbo-patterns.md](docs/stimulus-turbo-patterns.md).
- Redis-backed behavior matters. Sidekiq, caching, and some operational flows behave more realistically when Redis is available.
- PostgreSQL is the primary system of record. ClickHouse is optional and only needed when you want the higher-scale analytics path; S3-compatible archive storage is optional and only needed when you want compressed exports of older hot telemetry before pruning.
- ClickHouse `dual_write` is a temporary backfill and coverage-verification mode; supported dashboard analytics still read PostgreSQL until the operator switches to `read_preferred`. The legacy `LOGISTER_CLICKHOUSE_ENABLED=true` variable selects only dual write.
- The public docs are served from the separately deployed Cloudflare docs site at `logister.org/docs`, so app links intentionally leave the Rails app.
- On Fly, database preparation should run in the release phase rather than on every web boot. If your database provider gives you separate runtime and migration URLs, set `DATABASE_URL` to the runtime URL and `DATABASE_MIGRATION_URL` to the direct migration/admin URL.
- On Fly and other production hosts, keep the combined Sidekiq worker running, or run every split queue role described in [Redis and worker operations](docs/redis-worker-operations.md). Built-in schedules use durable Redis lookahead and do not require a separate cron service.

If you want Docker-backed local infra, or want ClickHouse and PostgreSQL running together locally, use:

- https://logister.org/docs/local-development/
- https://logister.org/docs/clickhouse/

If you are working on the static docs in `cloudflare-docs/`, use [cloudflare-docs/README.md](cloudflare-docs/README.md) for local preview and deployment notes.

The shortest Cloudflare Pages workflow is:

```bash
wrangler pages dev cloudflare-docs
```

Update the static HTML under `cloudflare-docs/`, run `npm ci` and `bin/build-cloudflare-docs` to regenerate metadata and the Pagefind search index, then deploy with the configured GitHub Actions workflow or a manual command like:

```bash
wrangler pages deploy cloudflare-docs --project-name=<project>
```

Use [cloudflare-docs/README.md](cloudflare-docs/README.md) for the full Cloudflare Pages setup, required secrets, analytics variables, and deployment details.

## License

Logister's code is released under the [MIT License](LICENSE). You can use, fork, modify, self-host, and redistribute the code, including for commercial purposes, as long as the license notice is preserved.

## Brand and trademark

The Logister name, logo, wordmark, visual identity, and brand assets are not licensed for use in forks, hosted services, redistributed versions, commercial offerings, or other modified distributions. Public forks and rebranded versions should replace Logister branding with their own branding and avoid implying endorsement by the official Logister project. See [TRADEMARKS.md](TRADEMARKS.md).

## Project documentation

| Document | Description |
|----------|-------------|
| [TESTING.md](TESTING.md) | Running tests with RSpec, test layout, and system specs |
| [CONTRIBUTING.md](CONTRIBUTING.md) | How to contribute, report bugs, and submit changes |
| [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md) | Community standards and expected behavior |
| [SECURITY.md](SECURITY.md) | Security policy and how to report vulnerabilities |
| [LICENSE](LICENSE) | MIT License for using, forking, modifying, self-hosting, and redistributing the Logister code |
| [TRADEMARKS.md](TRADEMARKS.md) | Logister brand and trademark policy for forks, hosted services, and redistributed versions |
| [AGENTS.md](AGENTS.md) | Architecture and conventions for AI agents and contributors |
| [CHANGELOG.md](CHANGELOG.md) | User-facing app release history |
| [docs/documentation-style-guide.md](docs/documentation-style-guide.md) | Public docs voice, page structure, subpage rules, and maintenance checklist |
| [docs/stimulus-turbo-patterns.md](docs/stimulus-turbo-patterns.md) | Hotwire, Turbo, Stimulus, third-party JS, and asset pipeline conventions |
| [docs/metrics-reference.md](docs/metrics-reference.md) | Telemetry families, Insights metrics, add-on support matrix, reporting fields, and collection boundaries |
| [docs/mobile-add-ons.md](docs/mobile-add-ons.md) | Android and iOS package manager setup, SDK usage examples, release mechanics, and mobile telemetry boundaries |
| [docs/openapi.yaml](docs/openapi.yaml) | OpenAPI contract for the public ingest and check-in APIs |
| [docs/postman/logister-api.postman_collection.json](docs/postman/logister-api.postman_collection.json) | Postman collection with example requests for every supported event family |
| [docs/telemetry-architecture.md](docs/telemetry-architecture.md) | Target ownership, durable write/read paths, queue topology, lifecycle rules, and the BigQuery decision |
| [docs/telemetry-storage-retention.md](docs/telemetry-storage-retention.md) | ClickHouse readiness, S3 archive exports, hot telemetry pruning, and Redis retry cleanup |
| [docs/redis-worker-operations.md](docs/redis-worker-operations.md) | Redis role isolation, durable Sidekiq requirements, queue scaling, readiness diagnostics, and `DB_POOL` sizing |
| [docs/cfml_ingestion_guide.md](docs/cfml_ingestion_guide.md) | GitHub-facing pointer to the canonical CFML docs |

## Source and related repos

- Logister app: https://github.com/taimoorq/logister
- Logister CLI: https://github.com/taimoorq/logister-cli
- Homebrew tap: https://github.com/taimoorq/homebrew-logister
- Scoop bucket: https://github.com/taimoorq/scoop-logister
- Ruby package: https://github.com/taimoorq/logister-ruby
- .NET package: https://github.com/taimoorq/logister-dotnet
- Python package: https://github.com/taimoorq/logister-python
- JavaScript package: https://github.com/taimoorq/logister-js
- Android package: https://github.com/taimoorq/logister-android
- iOS package: https://github.com/taimoorq/logister-ios
- RubyGems: https://rubygems.org/gems/logister-ruby
- NuGet base package: https://www.nuget.org/packages/Logister
- NuGet ASP.NET Core package: https://www.nuget.org/packages/Logister.AspNetCore
- PyPI: https://pypi.org/project/logister-python/
- npm: https://www.npmjs.com/package/logister-js
- Maven Central: https://central.sonatype.com/artifact/org.logister/logister-android
- Swift Package Manager releases: https://github.com/taimoorq/logister-ios/releases

### Investigate connected mobile and backend projects

Logister 3.8 enriches related requests with HTTP outcomes, duration scope, app
build/device context, issue ownership and exact request links. Connected impact
reports are available from overview, inbox, activity, performance, releases and
deployments, with optional inbox evidence badges and JSON exports. Existing
error emails resolve related context under the recipient's current permissions.

These views require the existing instance/project opt-ins and explicit environment
mappings. Reports show bounded observed evidence and coverage, not complete
traffic or proof of root cause. Read the [request correlation guide](https://logister.org/docs/request-correlation/)
for setup, SDK release requirements and limitations.
