# Ecosystem releases

Logister’s backend, CLI, SDKs, container images, and package-manager metadata are independent open-source artifacts. They do not share a version number, but a backend contract change must make its effect on every consumer explicit.

## Sources of truth

- `VERSION` is the backend release version. The top changelog entry and OpenAPI `info.version` must match it.
- `config/ecosystem.yml` lists public contracts, consumers, version sources, release workflows, and channels.
- `config/release-impact/*.yml` records compatibility, activation order, exact contract hashes, and a bump decision for every affected consumer.
- `config/release-sets/v<version>.yml` records the independently chosen target version and public channels for the release set.
- `config/ecosystem-versions.json` contains only versions already verified from their public channels. Public docs read this catalog rather than local companion worktrees.

These are public release metadata. Never put credentials, customer data, private incident evidence, local paths, or workspace planning notes in them. GitHub Actions secret names may be documented; secret values stay in provider secret stores.

## Publication flow

1. Rails CI validates tests, public-source safety, release impact, release set, and version identity. CI does not deploy.
2. A successful current-`main` commit creates the new backend tag. The tag workflow builds one canonical image, copies that digest to public registry mirrors, deploys the same digest to Fly, and verifies the runtime identity before creating or repairing the GitHub Release.
3. After Rails CI, required add-ons receive an immutable, checksum-pinned release-set dispatch. A listener checks the add-on’s `main` version, changelog, and public-source scan. Missing work becomes a public readiness issue.
4. Updating an add-on’s functionality, tests, docs, version, and changelog and merging it to that repository’s protected `main` triggers its own tag and publication workflow.
5. The ecosystem reconciler re-reads GitHub Releases and every declared registry. CLI completion also requires npm, Homebrew, and Scoop to expose the same canonical tarball checksum.
6. Only a complete reconciliation attaches the public release-set receipt, updates the verified version catalog through a pull request, refreshes docs, and marks `release/ecosystem` successful on the backend release commit.

Publication workflows are idempotent. A missing downstream artifact is repaired from the already verified immutable source when possible. A conflicting immutable tag or artifact fails closed and requires a new version rather than overwriting public history.

## The catalog pull request

Step 6 opens a pull request from `bot/release-catalog-v<version>`. It replaces `config/ecosystem-versions.json` with the verified versions and runs `bin/sync-doc-versions`, which rewrites the version references in the README, `public/llms*.txt`, the static docs, and the views. The job regenerates the branch from `main` every day until the pull request merges.

Some of those files belong to the `integration_discovery` contract, but the pull request needs no release-impact record. Each version it publishes was already decided in the release set that shipped it, and `bin/check-release-set` still rejects a catalog whose versions fall outside the current release set. `bin/check-release-impact` recognizes the pull request by rebuilding it: it takes the base commit, puts the new catalog in, runs the base commit's `bin/sync-doc-versions`, and compares the result with the pull request. When the two match, it validates every record, as `--all` does, and asks for no new decision.

- Any other change in the same pull request makes it an ordinary release-sensitive change again. That includes a hand edit to a file the sync rewrote, an added or removed file, and a change to `bin/sync-doc-versions` itself. The check then names the paths that differ.
- Release-impact records are left out of the comparison and validated on their own. When a mobile version changes, `docs/mobile-add-ons.md` changes with it, and the job refreshes the `integration_discovery` hash in the current release's records and in any record added at the same version since that release. A publication that leaves one of those hashes stale fails.
- The same rule covers the push to `main` after the merge.

The reconcile run ends in failure while a catalog pull request is open, and its `release/ecosystem` status reads "Verified catalog update is pending on main". The first run after the merge succeeds. The job turns on auto-merge, but `main` requires an approving review, and GitHub does not let the author of a pull request approve it. While the catalog bot credential belongs to the maintainer, the maintainer merges the pull request by hand.

The job follows `VERSION` on `main`. Once `main` moves to a later backend version, the job stops regenerating the earlier branch and opens a new pull request when the later release is verified. Close the earlier one.

## Adding an add-on

An add-on joins the ecosystem in the backend release pull request that first lists it, because the release-set check compares the current release set with `config/ecosystem.yml`.

1. Add the add-on to `config/ecosystem.yml` with `listed_from` set to that backend version, and add it to the `consumers` of each contract it depends on. Release sets of earlier backend versions must not list it; every set from `listed_from` on must.
2. List it in `config/release-sets/v<version>.yml`. An add-on with no public release yet uses the baseline `0.0.0` and must release a version in that set.
3. Leave it out of `config/ecosystem-versions.json`. A first release enters the catalog only when reconciliation has read the target version from every channel.
4. Give reconciliation a way to read each of its channels. An npm add-on needs an entry in `NPM_PACKAGES` in `lib/logister/release_set_reconciler.rb`, and the add-on's repository must be public so its GitHub Release can be read.
5. Give the release-dispatch credential access to the add-on's repository, and add the `logister-release-impact` listener workflow to it.

## Local checks

```sh
bin/check-release-impact --all
bin/check-release-set
bin/release-identity
bin/sync-doc-versions --check
scripts/publication-safety-check.sh
```

`bin/reconcile-release-set` reads live public registries and is intended for the scheduled GitHub Actions reconciliation after releases have been published.
