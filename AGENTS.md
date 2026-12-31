# Logister — Architecture and conventions for agents

This document describes how the app is structured so agents and contributors can follow the same patterns (Rails way, Hotwire, Turbo). For setup, deployment, and API details, see the [README](README.md).

## Rails way (DHH / Basecamp style)

- **Server-rendered HTML first.** Controllers render ERB. Use Turbo to update parts of the page without full reloads; avoid building a separate JSON API for the main UI.
- **Convention over configuration.** Stick to standard Rails naming (controllers, views, partials, `dom_id`), standard REST, and standard locations for concerns, jobs, and services.
- **One place for each concern.** Business logic in models or service objects; request/response in controllers; structure and copy in views; minimal JS in Stimulus controllers.
- **Turbo Drive everywhere by default.** Normal links and forms use Turbo (no full page reload) unless opted out with `data: { turbo: false }` (e.g. sign in / sign up for Devise).
- **Turbo Frames for “within-page” updates.** When only a section of the page should change (e.g. inbox list, error detail, API keys table), wrap that section in a `<turbo-frame id="…">` and target it from links/forms or respond with Turbo Streams.
- **Stimulus for behavior, not for data.** Use Stimulus for toggles, filters, debouncing, and small UI behavior. Keep state in the DOM or in the server response; avoid building a separate client data layer.

## Hotwire / Turbo usage

### Turbo 8 enhancements (morphing + view transitions)

When using **Turbo 8**, the layout enables:

- **View transitions** (`<meta name="turbo-view-transition" content="true">`): navigations and morphs are wrapped in the View Transitions API so the browser can crossfade/slide between states.
- **Morphing refresh** (`turbo-refresh-method: morph`, `turbo-refresh-scroll: preserve`): when a redirect returns HTML for the same page, Turbo diffs the new body and patches the DOM instead of replacing it, preserving scroll and focus.

Elements that move or appear/disappear have `view-transition-name` (and optionally `view-transition-class`) so they animate: project cards on the projects index, error rows in the inbox table, the error detail pane, and dashboard error-view cards. Custom duration is set in `application.tailwind.css` via `::view-transition-group(.project-card)` etc. On Turbo 7 these meta tags and styles are ignored (progressive enhancement).

### Turbo Drive (app-wide)

- Enabled by default. All `<a>` and `<form>` are handled by Turbo; the main content is replaced without a full reload.
- Sign in / sign up use `data: { turbo: false }` so Devise can do full-page redirects and flash as intended.

### Turbo Frames (targeted updates)

| Place | Frame id | Purpose |
|-------|----------|--------|
| Project inbox (show) | `project_inbox` | Inbox table; filter links and search form target this. |
| Project inbox (show) | `error_detail` | Error detail pane; row links target this. |
| Project settings | `project_api_keys` | Wraps API key form + table (streams update inside it). |
| Project settings | (none) | Memberships and assignment workload counts use streams only; no frame wrapper. |

- **Inbox:** `ProjectsController#show` and `ProjectEventsController#index` detect `Turbo-Frame: project_inbox` and render only `projects/inbox_table`. Row links use `data: { turbo_frame: "error_detail" }` so the detail pane updates.
- **Error detail:** `ProjectEventsController#show` detects `Turbo-Frame: error_detail` and renders `project_events/event_detail`. Actions (resolve/ignore/archive/reopen) use Turbo Stream responses that replace `project_inbox`, `inbox_counts`, and `error_detail`.

### Turbo Streams (multi-update responses)

Used when one action should update several DOM regions:

- **Error group actions** (`ErrorGroupsController`): PATCH resolve/ignore/archive/reopen respond with `format.turbo_stream` replacing `project_inbox`, `inbox_counts`, and `error_detail`.
- **Error assignment actions** (`ErrorGroupAssignmentsController`): PATCH/DELETE assignment update the inbox table, inbox counts, and detail pane while preserving current `filter`, `q`, and `assignee` params.
- **API keys** (`ApiKeysController`): Create responds with prepend row + replace “new token” message; destroy responds with remove row. Buttons/forms use `data: { turbo_stream: true }` where needed so the request accepts Turbo Stream.
- **Project memberships** (`ProjectMembershipsController`): Create responds with append row + replace message; destroy responds with remove row and refreshes assignment workload counts when needed.

### Stimulus controllers

| Controller | Where | Role |
|------------|--------|------|
| `inbox` | Project show | Debounced search (submit form into frame), filter tab active state, row selection highlight. |
| `tabs` | Error detail (stacktrace / context / occurrences / logs) | Switch panels. |
| `local_time` | Body | Convert `<time data-local="…">` to user’s local timezone. |
| `nav` | Layout nav | Mobile menu and project/account dropdown open/close, escape and outside-click close. |
| `project_search` | Projects index | Client-side filter of project cards by name/slug. |
| `dashboard_explorer` | Dashboard | Render ECharts, fetch scoped explorer data from Rails endpoints, and connect chart selections to server summaries. |
| `dialog` | Settings removal dialogs | Open a `<dialog>` as a modal, lock the confirm button behind a typed phrase, and answer Turbo's confirm for forms that name a dialog. |
| `draft` | Settings forms with typed fields | Show the Unsaved changes bar while fields differ from what is saved, and ask before the page is left. |
| `draft_first` | Settings forms that leave a page with a draft (archive, restore, remove a repository) | Settle what was typed before the form is sent, so its result is not held behind the leave question. |
| `autosave` | Settings switches and list choices | Submit the change at once, show "Saved" in the row, and put the control back if the save fails. |
| `landing` | Settings frame, task steps, finish screen | Move keyboard focus to the step's heading, or to the message when something was refused. |
| `email-change` | My account | Show the current password field only while the email differs from the saved one. |
| `repository_picker` | Connect GitHub, pick repositories | Filter the list by name and keep the button's count in step with what is ticked. |
| `retention_cost` | Change how long data is kept | Load what the picked period costs into its frame before it can be saved. |

- All JS behavior that isn’t “just a link/form” lives in a Stimulus controller; no inline scripts in the layout (except optional third-party snippets).
- Controllers are in `app/javascript/controllers/` and are loaded via importmap.

## Settings pieces

The settings screens are built from shared pieces. The helpers are in `app/helpers/settings_ui_helper.rb`, the partials in `app/views/shared/settings/`, and the styles are the `st-` classes in `application.tailwind.css`. Use them for new settings work instead of page-specific markup.

| Piece | Helper | Notes |
|-------|--------|-------|
| Frame | `settings_frame(navigation:, title:)` with a `SettingsNavigation` | Side navigation from 768px up; `SettingsNavigation.item(..., attention: true)` puts a dot on a page that needs a look. On a phone the overview's rows are the navigation and other pages get a back link. An area that is one page leaves `navigation:` out and gets one centred column. |
| Groups and rows | `settings_group`, `settings_row`, `settings_lock_tag` | A row shows its current value. `href:` makes it a link with a chevron; a block is its trailing control; `danger:` and `locked:` are the variants. A row is a link or holds a control, never both. |
| Save at once | `settings_switch`, `settings_choice` | The row needs an `id`. The action answers with `render_settings_saved(row_id)` or `render_settings_not_saved(row_id, message)` from the `SettingsFeedback` concern. |
| Unsaved changes | `settings_draft_data`, `settings_draft_bar`, `settings_leave_dialog` | For typed fields. Put the bar and the leave dialog inside the form. Pass `dirty: true` when a refused save re-renders the form. |
| Removal dialog | `settings_dialog`, `settings_confirm_data` | Give the form `data: settings_confirm_data(dialog_id, message)`. The dialog holds no form, so it can sit inside one. |
| Field error | `settings_field_error(id, message)` | Goes right under the field, which carries `aria-invalid` and `aria-describedby`. Give `focus: true` to the first one only. |
| Banner | `settings_banner`, `flash_settings_banner` | One sentence of what changed, then what happens next. The frame shows the flash version once. |
| Task | `layout "task"` with `@task_frame` (a `TaskFrame`), `settings_task_step`, `settings_task_footer`, `settings_finish` | Full width, no settings navigation. One named primary button per step; Back names the step it returns to. |

- **A removal asks through a dialog, not `turbo_confirm` alone.** `turbo_confirm` stays on the form as the fallback: a form that names no dialog still gets the browser's own confirm. A link with `data-turbo-method` cannot name a dialog; use `button_to`.
- **Typed fields are a draft; switches and list choices save at once.** Do not mix the two in one form.
- **Focus is part of the piece.** The dialog takes focus when it opens and returns it to the opener when it closes. A task step opens on its heading. A refusal uses `settings_banner(..., tone: :danger, focus: true)`.
- **The leave check cannot hold the browser's Back button.** It asks before a Turbo visit, a reload and a closed tab.
- **See them at `/dev/settings-kit`.** The sample screens are routed in development and test only and use made-up data. `spec/system/settings_pieces_spec.rb` drives them.

## Where things live

- **Controllers:** Standard REST; shared logic in `ApplicationController` or concerns (e.g. `ProjectInboxData`).
- **Views:** One directory per resource; partials with leading `_`; shared partials under `shared/` (e.g. `shared/widgets/_sparkline.html.erb`).
- **Partials for streams:** Rows and one-off messages used by Turbo Streams live next to the resource (e.g. `api_keys/_row.html.erb`, `project_memberships/_row.html.erb`).
- **Models:** Domain logic, scopes, and small helpers; heavy or cross-model logic in service objects under `app/services/` (e.g. `ErrorGroupingService`, `Logister::ClickhouseClient`). Keep reusable aggregates like `ProjectAssignmentSummary` small and easy to test.
- **Jobs:** Sidekiq jobs in `app/jobs/`; enqueued from controllers, models, or scheduled worker entrypoints as needed. Project error notification jobs should skip archived projects.

## Adding new “single-place” behavior

1. **Only a list or a detail pane updates:** Wrap that block in a `<turbo-frame id="unique_id">`. From elsewhere, use `data: { turbo_frame: "unique_id" }` (and optional `turbo_action: "advance"` for history). In the controller, branch on `turbo_frame_request?` and `request.headers["Turbo-Frame"]` and render the partial that contains the same frame id.
2. **One action updates several areas:** Use `respond_to format.turbo_stream` and `render turbo_stream: [ turbo_stream.replace(...), turbo_stream.prepend(...), ... ]`. Give target elements stable `id`s (often `dom_id(record)` for rows).
3. **Small UI behavior (filter, toggle, debounce):** Add a Stimulus controller and use `data-controller`, `data-action`, `data-*-target` in the view.

## Testing

- Request specs exercise controllers and Turbo: frame and stream responses are tested by hitting the same actions with the right params and headers (or by using the same URLs as the front end and asserting on response body or redirects).
- No need to duplicate full UX in system tests for every Turbo path; use request specs for “this action returns this frame/stream” and system tests for a few critical flows if desired.

## Implementation learnings

### Asset pipeline and Tailwind

- **This app uses Propshaft, not Sprockets.** Treat asset loading the Rails 8 / Propshaft way. Do not add Sprockets-style cache-busting path hacks such as `/assets/tailwind.css?v=...` unless there is a very specific reason and you have confirmed Propshaft ownership of that path.
- **Use the shared layout helpers for assets.** Both `application` and `docs` layouts should load CSS/JS through shared helpers in `ApplicationHelper` so the app has one asset-loading path:
  - `app_stylesheet_tags`
  - `app_javascript_tags`
- **Tailwind comes from `app/assets/builds/tailwind.css`.** `tailwindcss-rails` builds from `app/assets/tailwind/application.css`, which imports `app/assets/stylesheets/application.tailwind.css`. When docs or app styling changes, rebuild with `bin/rails tailwindcss:build` or run `bin/dev`.
- **Do not trust stale compiled files in `public/assets`.** If styling looks inexplicably old in development, inspect what stylesheet URL the page is loading. A stale digested CSS file can mask new styles even when `app/assets/builds/tailwind.css` is correct.
- **In development, prefer aggressive cache invalidation for asset debugging.** `config/environments/development.rb` should not set long-lived public cache headers while debugging stylesheet issues. If changes seem invisible, check the browser’s loaded CSS asset before assuming the views are wrong.

### Documentation section

- **Public docs no longer live in the Rails app.** Canonical docs are served at `https://logister.org/docs`, but the content origin is the standalone static site in `cloudflare-docs/`.
- **Rails should use the configured docs URL.** Use the shared docs URL helpers in `ApplicationHelper` / `ProjectsHelper` instead of hardcoding `/docs` paths in new app UI.
- **The main-domain docs path is owned by Cloudflare.** Production traffic for `logister.org/docs` and `logister.org/docs/*` should hit the Worker proxy before Rails, then proxy to the Cloudflare Pages docs origin.
- **Legacy docs hostnames should redirect permanently.** Keep `docs.logister.org` routed through the docs Worker as a 301 redirect surface to `https://logister.org/docs/...`; do not serve duplicate docs content from the old hostname.
- **The static docs are a product surface, not a markdown dump.** Update `cloudflare-docs/` pages directly when changing setup, deployment, API, or integration guidance.
- **Write docs like a practical self-hosted operator manual.** Keep the Bugsink-inspired style we settled on: task-first, concise, self-hosting-aware, and useful to someone configuring a real instance. Prefer exact settings, UI paths, commands, required permissions, verification steps, and symptom-driven troubleshooting over broad product copy.
- **Use the docs style guide as the AI instruction for new docs work.** Before adding or rewriting public docs, read [docs/documentation-style-guide.md](docs/documentation-style-guide.md) and follow its page shape, tone, and maintenance checklist.
- **Start docs from audience and job-to-be-done.** Before writing, name the reader and the action they came to finish: first-time self-hoster, app developer integrating an SDK, project user triaging an error, admin configuring email, or maintainer releasing packages. Put the shortest successful path near the top, then add context.
- **Docs content should follow a consistent guide shape.** The preferred flow is:
  1. Short overview
  2. Prerequisites or before-you-start context
  3. Step-by-step setup or usage flow
  4. Verification section
  5. Next steps or troubleshooting
- **Make docs useful as Tier 0 support.** Every setup, integration, and operations page should answer the common support question without requiring Slack or source-code archaeology. Include how to verify the result, what failure looks like, where logs or UI status appear, and what to try next.
- **Do not overload one public docs page with every related setting.** When a feature has several user intents, make a short overview/hub page and split the detailed guidance into focused subpages. The hub should answer "which path do I need?" and each subpage should answer one concrete operator or user question.
- **Group docs by the user's purpose, not by the database shape.** For example, notification docs should be separated into setup requirements, error triage, project health, workflow routing, digests/delivery, and operational notices. Retention docs should separate policy choices, archive storage, and job verification.
- **Make relationships between settings visible.** If a page has controls or examples, explain which section owns which outcome so users can tell similar options apart. Avoid placing a long form or option list under one generic heading when smaller cards, sections, or subpages would make the mental model clearer.
- **Show the product when visual context matters.** Prefer real screenshots, payload examples, diagrams, or compact tables over abstract descriptions. Screenshots need useful alt text, stable dimensions, and files available under `cloudflare-docs/assets/screenshots/` after `bin/build-cloudflare-docs`. Use full-width screenshots for broad scan views; use paired columns for tall forms, narrow panels, settings cards, or focused controls that read better beside explanatory text. Do not scale screenshots larger than the UI would reasonably appear in the app.
- **Keep docs freshness tied to verified public releases.** `config/ecosystem-versions.json` is the committed catalog of versions already re-read from every public channel. `bin/sync-doc-versions` must use that catalog, never neighboring worktrees or unpublished package metadata. Release-set reconciliation updates the catalog through a reviewed pull request only after all required channels agree.
- **Add feedback and maintenance paths.** User-facing docs should make the next correction path obvious through support, GitHub issues, or troubleshooting links. When a page changes because of a support question, fold the durable lesson back into the page or the style guide.
- **Avoid checking in completed planning artifacts.** Once a plan has shipped and its durable lessons are captured in `AGENTS.md`, a runbook, the changelog, tests, or public docs, remove the completed plan/roadmap file instead of carrying stale checklist docs forward.
- **Keep docs hosting concerns separate from Rails concerns.** Analytics, docs robots, docs sitemap, and docs metadata for the configured docs URL belong in `cloudflare-docs/`, not in the Rails layouts or gem setup.

### Authentication hardening

- **Devise create actions must stay rate limited.** Public auth submissions for sessions, registrations, password resets, and confirmation resends should use `DeviseRateLimitGuard` from `app/controllers/concerns/`, not ad hoc controller code.
- **Use the existing Rails cache backend.** Auth throttles should count through `Rails.cache`; production already stores cache data in Redis. Do not add Rack::Attack or another middleware unless there is a clear need for app-wide throttling outside controller actions.
- **Run auth throttles before Devise and Turnstile.** Devise controllers install their own `prepend_before_action` callbacks and Turnstile can redirect before the action. New auth throttles should be prepended so abusive requests are counted before Devise or bot verification halts the request.
- **Use layered identities.** Protect high-volume actions by source IP and protect email-driven actions by normalized email. Email identities must be hashed before they are used in cache keys; never store raw email addresses in rate-limit keys.
- **Prefer safe failure behavior.** If the cache is unavailable, log a warning and fail open rather than blocking all sign-ins. When a limit is exceeded, return `429 Too Many Requests` with a `Retry-After` header and emit the standard `rate_limit.action_controller` notification.
- **Document and test limit changes together.** When limits or identities change, update [docs/auth-rate-limiting.md](docs/auth-rate-limiting.md) and request specs under `spec/requests/users/`.

### SEO and crawl surfaces

- **Treat app and docs deployment concerns as separate, even when they share a hostname.** The official public app is `https://logister.org` and the official public docs are `https://logister.org/docs`, but forks can configure their own values with `LOGISTER_PUBLIC_URL` and `LOGISTER_DOCS_URL`. Each surface should own its canonical URLs, robots policy, and sitemap.
- **The Rails sitemap is intentionally app-only.** `app/views/home/sitemap.xml.builder` should include only Rails-hosted public pages like home/about/privacy/terms, not external docs URLs.
- **Use dynamic `robots.txt` for discovery across public surfaces.** `home#robots` advertises both the app sitemap and the docs sitemap so crawlers can discover both surfaces from the main domain. It must derive the app URL from Rails URL settings / `LOGISTER_PUBLIC_URL` and the docs URL from `LOGISTER_DOCS_URL`; do not reintroduce a hardcoded `public/robots.txt`.
- **Generate static docs metadata before deploy.** Run `bin/build-cloudflare-docs` when docs pages change so `cloudflare-docs/sitemap.xml` and `cloudflare-docs/robots.txt` include the current docs pages and the configured `LOGISTER_DOCS_URL`.
- **Keep `llms.txt` current with the real product shape.** `public/llms.txt` should describe the self-hosted app, supported languages, companion packages, and public docs URLs. It should also point directly to `https://logister.org/docs/llms.txt` as the docs AI map. The docs-specific `cloudflare-docs/llms.txt` should stay focused on public documentation pages. Neither file should drift back to a Ruby-only description.
- **Static docs pages should carry strong metadata.** In `cloudflare-docs/`, keep page-level canonical tags, `robots`, Open Graph, Twitter tags, and JSON-LD structured data aligned with the actual audience and technology on each page.

### Hotwire, Turbo, and Stimulus

- **Treat the rendered server state as canonical and use optimistic attributes only as a temporary projection.** For fast feedback, Stimulus may toggle one semantic attribute such as `aria-selected`, `aria-current`, or `aria-busy`; a successful Turbo response must reconcile it from server-rendered HTML, and fetch/frame errors must restore the previous state. This follows the small-controller pattern in [Smooth UI animations on server-rendered HTML](https://blog.siami.fr/smooth-ui-animations-on-server-rendered-html).
- **Keep frame-owned state inside the frame response.** Headers, pagination state, active sort labels, and state metadata that change with a Turbo Frame request must render inside that frame. When controls intentionally live outside the frame, return a state URL/data contract and let a small Stimulus reconciliation method update those controls after `turbo:frame-load` and browser-history restoration.
- **Use stable, unique transition identities.** Give durable records `dom_id`-based `view-transition-name` values and group them with `view-transition-class`; give each persistent pane one stable name. Let Turbo wrap morphs and navigations through the layout meta tag—do not call `document.startViewTransition()` from feature controllers.
- **Prefer native Turbo navigation over programmatic frame mutation.** Keep a real link or form as the accessible action and trigger that element when a larger row is clickable. This preserves frame targeting, `data-turbo-action`, history, fallback navigation, and Turbo lifecycle events.
- **Respect motion and focus.** Keep `prefers-reduced-motion` coverage for transition groups, use roving tab focus for `role="tab"` navigation, and avoid forced page scrolling during ordinary frame replacement when Turbo morphing and scroll preservation already own it.

- **Cloudflare docs are plain static pages.** The Rails app links to the configured `LOGISTER_DOCS_URL`; do not assume the static docs have the Rails importmap, Turbo, or Stimulus runtime.
- **Keep JS boot standard.** Turbo is loaded in `app/javascript/application.js`, Stimulus controllers are registered in `app/javascript/controllers/index.js`, and layouts should use `app_javascript_tags` so importmap and npm-backed classic scripts share one path.
- **Use Stimulus for small behavior only.** Existing docs behavior such as copy buttons and nav toggles should remain Stimulus-driven or simple DOM behavior, not custom page-specific JS frameworks.
- **Prefer Stimulus actions and lifecycle over page-load JavaScript.** Attach behavior with `data-controller`, `data-action`, targets, and values. Initialize third-party UI in `connect()`, dispose it in `disconnect()`, and use `turbo:before-cache@document` to remove transient DOM before Turbo snapshots the page. See [docs/stimulus-turbo-patterns.md](docs/stimulus-turbo-patterns.md).
- **Classify npm browser bundles before wiring them.** ES module builds belong in `config/importmap.rb` and Stimulus imports. UMD/IIFE browser bundles belong in the shared layout helper with `javascript_include_tag`, then Stimulus should read the package's `window` global.
- **When debugging rendering, separate HTML issues from CSS issues.** First confirm the expected classes are present in the rendered HTML. Then confirm the final compiled CSS actually contains selectors for those classes. This prevents wasting time changing views when the real problem is stale or missing assets.

### Color and contrast

- **Use semantic color roles from `:root`.** Canvas, surface, text, muted text, placeholder, decorative border, control border, focus, selection, and status colors live in `app/assets/stylesheets/application.tailwind.css`. Reuse those roles through shared component classes instead of adding page-specific color literals.
- **Meet WCAG 2.2 AA for approved pairs.** Normal text needs at least 4.5:1 contrast; meaningful controls, boundaries, and focus indicators need at least 3:1. Active and status states also need a written label, selected attribute, outline, weight, or another cue beyond hue alone.
- **Keep control and decorative borders separate.** Use `--app-control-border` for form controls and other boundaries users must perceive. Keep `--app-border` and `--app-border-strong` for cards and decorative dividers.
- **Update the contrast contract with new roles.** Add every new approved foreground/background pair to `spec/stylesheets/ui_contrast_spec.rb`, then run `bundle exec rspec spec/stylesheets/ui_contrast_spec.rb` and rebuild Tailwind before browser review.

### Working habits that helped

- **Inspect the actual asset URL rendered in HTML.** It quickly answers whether the browser is loading fresh CSS or an old digested file.
- **Check the compiled asset, not just the source stylesheet.** When styles seem missing, inspect both `app/assets/stylesheets/application.tailwind.css` and the compiled `app/assets/builds/tailwind.css`.
- **Use request specs to lock in layout behavior.** For docs pages in particular, request specs should verify shared asset tags, importmap tags, Turbo metadata, and key content/anchors so layout regressions are easier to spot.

### Integrations and companion packages

- **Language and platform integrations are first-class project types.** The app currently recognizes Ruby, .NET / ASP.NET Core, Python, JavaScript / TypeScript, CFML, Cloudflare Pages, Android, and iOS projects. Project labels, settings copy, event presenters, and docs links should stay aligned with those supported integration kinds.
- **Client SDKs live in separate repos.** `logister-ruby`, `logister-dotnet`, `logister-python`, `logister-js`, `logister-android`, and `logister-ios` are companion packages with their own release cycles. Do not couple their version numbers or changelogs directly to this Rails app.
- **Mobile SDK package managers are part of the integration contract.** Android publishes as `org.logister:logister-android` through Maven Central after a Sonatype Central Portal deployment is published. iOS publishes through Swift Package Manager from `https://github.com/taimoorq/logister-ios.git` and semantic version tags. Keep [docs/mobile-add-ons.md](docs/mobile-add-ons.md) current when mobile setup or release behavior changes.
- **The Rails app should explain what package to use, not re-implement package docs.** In project settings and marketing pages, point users to the canonical integration docs and package repos instead of duplicating large SDK setup guides inside the app.
- **When adding a new integration, update all discovery surfaces together.** That includes:
  - project integration labels and settings guidance
  - project event presenters and request/activity/performance copy when the language has specific event shapes
  - external docs nav and sitemap in `cloudflare-docs/`
  - `public/llms.txt` and `public/llms-full.txt`
  - `cloudflare-docs/llms.txt` and `cloudflare-docs/llms-full.txt`
  - public marketing/about copy if the supported-language story changes

### Deploy and release learnings

- **On Fly, database setup belongs in the release phase.** `fly.toml` uses `release_command = './bin/release'`; the web entrypoint should not also prepare the database on every boot.
- **Docs deployment is independent of app deployment.** Changes under `cloudflare-docs/` ship through the Cloudflare Pages workflow, not the Rails deploy path.
- **App and package releases are separate.** This repo’s releases describe the Rails app and hosted/self-hosted product. `logister-js` and other client packages should keep their own changelog, tags, and GitHub releases.
- **A Logister app release starts from `VERSION`.** `VERSION`, the first `CHANGELOG.md` release, and OpenAPI `info.version` must agree. CI never deploys. After CI succeeds for the current protected `main` tip, `release-from-main.yml` creates a new immutable tag only when the version changed; `release.yml` then publishes, verifies, and deploys one canonical container digest. Existing tags enter reconciliation instead of skipping recovery.
- **Beta app releases stay prereleases.** Hyphenated app versions such as `v2.0.0-beta.4` are intentionally published as GitHub prereleases and should not become the repository's stable `Latest` release or the `latest` container tag. Keep the stable `Latest` badge on the newest non-prerelease until a stable version such as `v2.0.0` ships.
- **A new Logister app version requires a checked-in release-impact decision.** Update `config/release-impact/*.yml` for every changed contract family and give every consumer an explicit independent bump decision and public reason. Add the target versions and channels to `config/release-sets/v<version>.yml`; `bin/check-release-impact`, `bin/check-release-set`, and the dispatcher must pass before the release is ready.
- **Prepare affected SDK releases in the same sweep.** If a companion package needs code or docs changes to support the app release, update its README, changelog, package version, tests, and release workflow as needed. Bump only the SDKs that changed. Merge the matching version and changelog to protected `main`; the current-main workflow creates the immutable tag only after that commit’s CI succeeds.
- **Keep package managers and GitHub releases aligned.** For SDK repos, a version is not ready if GitHub shows a release but RubyGems, NuGet, npm, PyPI, Maven Central, or Swift Package Manager would not publish the same version from the release workflow. Verify the workflow publishes or exposes the package artifact first, then creates or updates the matching GitHub release, and clearly report any missing secrets, trusted-publisher setup, Sonatype manual publish step, or SwiftPM tag issue.
- **Release complete features across every public surface.** When a feature changes ingestion, monitoring, SDK behavior, self-hosting, or release distribution, update the Rails app, Cloudflare docs, app `llms` files, docs `llms` files, sitemap/robots metadata, changelog/release notes, image registry references, package READMEs, and companion SDK versions together. A feature is not release-ready if the code works but the public docs, package surfaces, or discovery files still describe the old behavior.
- **Version and publish each affected artifact deliberately.** The Rails app, Ruby gem, .NET SDK, Python package, JavaScript package, Android Maven package, iOS Swift package, Docker images, and optional Quay mirror have separate release mechanics. Bump only the artifacts that changed, keep their changelogs accurate, and verify their publish workflows before calling the update done.

### Helpful CLI workflow learnings

- **Use `gh` for repo configuration and release plumbing.** It is the fastest path for checking repo visibility, collaborators, Actions secrets/variables, and triggering or inspecting workflows. Prefer it over manual GitHub UI work when the change is operational and repeatable.
- **Use `wrangler` for Cloudflare Pages and Worker work.** It is the right CLI for authenticating against Cloudflare, creating Pages projects, deploying the static docs in `cloudflare-docs/`, and deploying the `/docs` Worker proxy. The docs deployment path is operationally separate from the Rails app, so treat Wrangler usage as part of the docs deployment toolchain.
- **Use `flyctl` for runtime deploy diagnosis.** Build failures, release-command hangs, machine state, and deploy logs are easiest to reason about with `flyctl`. It is especially useful for checking whether a failed deploy is a build issue or a release/runtime issue.
- **Prefer CLIs for repeatable ops, but keep secrets out of the repo.** `gh`, `wrangler`, and `flyctl` are great for configuration and deployment, but secrets should stay in the provider secret store or GitHub Actions secrets, not in tracked files.
- **Document the required CLIs in repo-facing docs.** When a workflow depends on `gh`, `wrangler`, or `flyctl`, keep that recommendation visible in the README or the relevant static docs page so contributors do not have to rediscover the toolchain.
