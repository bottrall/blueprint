# Setting up a project

How to set up a new bottrall project: the technologies to use, the reference files in [`references/`](references/), and everything outside the code (GitHub settings, Renovate, releases). There's no generator. Start from the references, adapt them to the project, and follow the steps here.

## Technologies

### Every repo

- **GitHub**, under `bottrall`, with **GitHub Actions** for CI and releases. Third-party Actions are pinned to commit hashes, with the version in a comment, and Renovate keeps them current; `bottrall/workshop`'s fix workflow stays on `@main`.
- **`bin/` scripts** for every task (setup, test, lint, typecheck, build, …). People, CI and agents run the same commands, so a local pass means a CI pass: `bin/ci` runs each `run: bin/...` line of `.github/workflows/ci.yml` in order, so a check added to CI runs locally too.
- **Conventional Commits** PR titles, squash-merged, so each title becomes the commit on `main`.
- **release-please** for anything that publishes: it turns those titles into the version bump and changelog. A gem or npm package publishes through the registry's **trusted publishing**, so no API key is stored anywhere.
- **Renovate**, configured and run centrally from `bottrall/workshop`, for weekly dependency updates.
- **AGENTS.md** for the conventions, started from [`references/common/AGENTS.md`](references/common/AGENTS.md). No `CLAUDE.md` and no `.claude/` directory.
- **MIT** license.

### Ruby

- **Ruby**, pinned in `.ruby-version` for development. A gem supports and tests every Ruby that hasn't reached end-of-life: the gemspec's `required_ruby_version` and `.rubocop.yml`'s `TargetRubyVersion` name the oldest of them, and CI tests each one plus `head` (allowed to fail). When a Ruby reaches end-of-life, raise the floor and drop it from CI.
- **Bundler**, with the lockfile committed.
- **Zeitwerk** for loading. A file's path matches its constant's name, and nothing in `lib/` is `require`d.
- **Minitest**, with the spec DSL (`describe` / `it`), and **SimpleCov** gating branch coverage at 100% on a whole test run (set up in the reference [`test/support/coverage.rb`](references/ruby/test/support/coverage.rb)). `bin/ci` also prints a report of tests out of order inside a `describe` ([`test/support/test_order.rb`](references/ruby/test/support/test_order.rb)), without failing.
- **RuboCop** through [`rubocop-bottrall`](packages/rubocop-bottrall/README.md), the shared style plus the `Bottrall/` cops.
- **Steep** with every diagnostic as an error, over **rbs-inline** annotations (`--opt-out`, so every file is annotated). Signatures live in `sig/generated` (written by `bin/generate`), `sig/manual` (hand-written, mirroring `lib/`, and declaring any other gem's type a shipped signature names) and `sig/_private` (stubs for other gems' gaps: shipped in the gem, but RBS skips `_` directories, so they never reach a project that installs it).
- **gem_rbs_collection**, pinned to one revision in `rbs_collection.yaml` so an upstream push can't break `bin/typecheck` with no gem change, for other gems' signatures.
- **Guard** to regenerate signatures on save (`bin/generate --watch`).
- **Rake** for the tasks behind `bin/`.

### TypeScript

- **Node**, pinned in `.nvmrc`. **pnpm** through corepack, pinned by `packageManager`. `pnpm-workspace.yaml` exempts bottrall's own packages (`@bottrall/*`) from pnpm's minimum release age, so a fresh release of one can be used at once; everything else waits.
- `package.json` has **no `scripts`**: `bin/` is the interface.
- **TypeScript**, strict, extending the shared `tsconfig` from [`@bottrall/oxlint-config`](packages/oxlint-config/README.md).
- **oxlint** and **oxfmt** through `@bottrall/oxlint-config`.
- **Vitest** with coverage enforced per file (the thresholds are in the reference [`vitest.config.ts`](references/typescript/vitest.config.ts)), and **Testing Library**. `bin/test` measures coverage only on a whole run, with no paths or flags, since a run of some files would fail every file it didn't reach. Tests sit beside the source as `*.test.ts(x)`.
- **[MSW](https://mswjs.io)** to answer the requests an app's tests make, so they run the real code that calls the API. **[`@msw/data`](https://github.com/mswjs/data)** collections hold the test data when a screen reads back what it writes. An app that calls no API leaves both out.
- **React Compiler**, through Babel, for the dev server and builds, so components don't need `useMemo`, `useCallback` or `memo`. Vitest runs without it, because the branches it adds would count against coverage; the end-to-end tests cover the compiled build.
- **Playwright** for end-to-end tests, run against the production build.
- **Vite** for builds and the dev server, and **mprocs** when `bin/dev` runs more than one process.
- **React**, with its own hooks for state, **TanStack Router** for routing, **Tailwind** with design tokens in `@theme`, and **valibot** to parse anything from outside.

### Web app with an API

One repo with two parts, each a project of its own: a JSON API in `api/`, on the Ruby stack above, and a React app in `web/`, on the TypeScript one. One image holds both, and one server runs it, so there's no CORS.

- **[skyward](https://github.com/bottrall/skyward)** for the API, on **Falcon**. The RBS signatures are the API contract: requests are checked against them, and the web app's client is generated from them.
- **SQLite** in WAL mode, one file on the server's own disk.
- **[hey-api](https://heyapi.dev)** to generate the web app's API client: a typed function, a valibot schema, a **TanStack Query** query or mutation and, for the tests, an MSW handler for each endpoint. The client is committed, so an API change shows up in the PR, and one that breaks a screen fails `bin/typecheck`. It's pinned exactly, since it's pre-1.0.
- **TanStack Query** for everything that comes from the server. React's own hooks hold only what belongs to the browser.
- **Docker** and **[Kamal](https://kamal-deploy.org)** to build, publish and deploy the image, through GitHub's container registry (GHCR).
- **Sentry**, hosted, for errors and traces from both parts, with a project for each (`<name>-api` and `<name>-web`).

## Reference files

| Folder                                             | For              | What's in it                                                                                             |
| -------------------------------------------------- | ---------------- | -------------------------------------------------------------------------------------------------------- |
| [`references/common/`](references/common/)         | every repo       | `AGENTS.md`, the shared workflows and the repo docs                                                      |
| [`references/ruby/`](references/ruby/)             | Ruby repos       | The `bin/` scripts, the CI and release workflows, release-please, and the Bundler, lint and type configs |
| [`references/typescript/`](references/typescript/) | TypeScript repos | The `bin/` scripts, the CI workflow, `package.json`, and the lint, format, build and test configs        |
| [`references/web-app/`](references/web-app/)       | Web apps         | The root's `bin/` scripts, workflows, Dockerfile and Kamal config, and what differs in `api/` and `web/` |

Start a new repo from `common/` and the stack's folder, or as [Web app layout](#web-app-layout) says, adapting each file to the project. A private repo leaves out `CODE_OF_CONDUCT.md` and `SECURITY.md` until it goes public. Then:

- **Fill in the placeholders**, then check none are left (`grep -rn '{{[a-z_]*}}' .`):
  - `{{name}}`: the project's name, e.g. `riffer-rig`;
  - `{{module}}`: the Ruby constant, e.g. `Riffer::Rig`;
  - `{{require_path}}`: the entry point under `lib/`, e.g. `riffer/rig`;
  - `{{description}}`: one sentence, with no single quotes, since the gemspec quotes it;
  - `{{year}}`: the year, for `LICENSE`;
  - `{{layout}}`: `AGENTS.md`'s `## Layout` section, as below;
  - in a web app with an API: `{{domain}}`, where it's served; `{{host}}` and `{{ssh_user}}`, the server Kamal deploys to and the user it signs in as; `{{registry_token_reference}}`, the 1Password reference (`op://vault/item/field`) of the GitHub token the server pulls the image with; and `{{sentry_org}}`, `{{api_sentry_dsn}}` and `{{web_sentry_dsn}}`.

  GitHub Actions expressions (`${{ … }}`) aren't placeholders.

- **Delete what the project doesn't use:** reference files, and `bin/` scripts with their rows in `CONTRIBUTING.md` and `AGENTS.md`.
- **Rename** `gem.gemspec` to `<name>.gemspec` if the project keeps it.
- **Make the scripts executable** (`chmod +x bin/*`).

### Ruby layout

- **Entry point.** `lib/<require_path>.rb` sets up Zeitwerk and defines the top-level module.
- **Version.** A project that releases keeps its version in `lib/<require_path>/version.rb`, which release-please bumps. The file assigns the constant under its namespace without reopening it, whether that's a module or a class, and `sig/manual/<require_path>/version.rbs` declares it, since rbs-inline skips a constant assigned that way:

  ```ruby
  # frozen_string_literal: true

  Riffer::Rig::VERSION = '0.1.0'
  ```

  ```rbs
  module Riffer::Rig
    VERSION: String
  end
  ```

  The reference gemspec reads the version out of that file rather than requiring it, since the namespace doesn't exist yet when the gemspec loads. Reopening the namespace instead (`module Riffer::Rig; VERSION = '0.1.0'; end`) fails Steep's `MethodDefinitionMissing` when the namespace has methods, and `Style/StaticClass` when it's a class.
- **Tests.** `test/` mirrors `lib/`; fixtures go in `test/fixtures/<topic>/` and shared test helpers in `test/support/`.
- **Signatures.** Create `sig/generated/`, `sig/manual/` and `sig/_private/`, each with a `.keep` until it has files.

### TypeScript layout

- **`index.html`** loads `src/main.tsx`.
- **`src/main.tsx`** is the composition root. It's the only file that touches browser globals or builds real collaborators.
- **`src/app.tsx`** holds the shell and the TanStack Router route tree, defined in code (`createRoute`) rather than generated from files.
- **`src/styles.css`** holds Tailwind, with the design tokens in `@theme` and their dark values under `prefers-color-scheme: dark`.
- **`src/lib/`** holds code that knows nothing about the project.
- **`src/modules/<feature>/`** holds one flat folder per feature, imported from outside only through its `index.ts`.
- **Imports** carry their `.ts` / `.tsx` extension and use `~/` for `src/`.

In an app that calls an API, a test gives `apiServer` (from [`test/api-server.ts`](references/typescript/test/api-server.ts)) a handler for each request it makes, with `apiServer.use(…)`. A request with no handler fails the test, even when the screen hides the error. [`test/setup.ts`](references/typescript/test/setup.ts) checks as each test ends, so a test has to wait for any request that follows another. An app that calls no API deletes `test/api-server.ts`, `msw`, `@msw/data` and what `test/setup.ts` does with the server.

Coverage leaves out only `src/main.tsx`, which can't run without a page and real collaborators. The end-to-end tests cover it.

### Web app layout

Put the repo together in this order, so that a later file replaces an earlier one of the same name:

1. `references/common/` at the root.
2. `references/ruby/` in `api/`, without `.github/`, `.gitattributes`, `.release-please-manifest.json`, `release-please-config.json`, `gem.gemspec`, `Guardfile` and `bin/build`, which are for a gem or for the root.
3. `references/typescript/` in `web/`, without `.github/`.
4. `references/web-app/` at the root.

Then create `api/modules/` and `api/db/migrate/`, each with a `.keep` until it has files, run `bin/setup`, and commit what `bin/generate` writes.

The root's `bin/` scripts run the script of the same name in each part that has one. `bin/lint` takes `--fix` and `bin/e2e` takes Playwright's flags, but none of them takes paths: to run some files, use the part's own script, with paths relative to that part (`api/bin/test test/app_test.rb`). So take `[paths]` and "pass files to run only those" off their rows in `AGENTS.md` and `CONTRIBUTING.md`.

`bin/build` builds the image, which builds the web app inside it. It needs Docker with Buildx, so `bin/ci` does too.

In `api/`, the Ruby layout applies, apart from its entry point and version:

- **`app.rb`** is the composition root. It wires collaborators together and mounts each API under `/api`. In production it also serves the web app's build.
- **`boot.rb`** loads `lib/` and `modules/` with Zeitwerk, connects to `DATABASE_URL` (or a SQLite file in `db/` without it) and sets up Sentry. **`config.ru`** is what Falcon serves.
- **`modules/<feature>/`** holds one folder per feature, and **`lib/`** what belongs to no single one.
- **`db/migrate/`** holds the migrations, which `api/bin/migration <name>` writes from the table classes. They run as a new container starts, while the old one still serves, so each has to work with the code before it: add in one release, remove in a later one.
- **`app.rb`, `boot.rb` and every file in `lib/` and `modules/`** start with `# rbs_inline: enabled`, since `skyward check` runs rbs-inline without `--opt-out`. `bin/dev` rewrites `sig/generated` as the code changes, so there's no Guard.

In `web/`, the TypeScript layout applies, with these additions:

- **`src/api/`** is the generated client. After changing an endpoint, run `bin/generate` and commit the result; `web/bin/check-client` fails when the two differ. Coverage and the linters leave it out, since it's hey-api's code. Never write a `fetch` by hand. Tests answer requests with the handlers in `src/api/msw.gen.ts` and build their `@msw/data` collections on the schemas in `src/api/valibot.gen.ts`, so test data has to fit the API's types. To answer with an error, give the handler a function: a plain body can only be a success.
- **`src/app.tsx`** exports the `router` that `src/main.tsx` renders.
- **`src/lib/query-client.ts`** marks every query stale after any successful mutation, so nobody keeps a list of which screen depends on what.

The end-to-end tests run against the real API, on an empty database.

**Sentry.** Neither part sends anything without a DSN. Request bodies, cookies and user details aren't sent: sentry-ruby leaves them out by default, and `src/main.tsx` turns them off in the browser. Exception messages and page addresses are, so an app whose data is private clears those in `before_send` / `beforeSend` too.

## AGENTS.md and README.md

Start `AGENTS.md` from [`references/common/AGENTS.md`](references/common/AGENTS.md):

- fill in the name and description;
- write `## Layout` for the repo: where things go, as in the layout sections above, then the repo's own rules, such as `## Releasing` when it publishes (release-please opens the release PR; never edit the version or `CHANGELOG.md` by hand);
- delete the rows for `bin/` scripts the repo doesn't have, and `## Ruby typing` in a repo without Ruby.

`README.md` holds:

- the name and description;
- how to install or run it, and how to use it;
- in a public repo, `## Contributing` (pointing to `CONTRIBUTING.md`) and `## License` at the end.

## Creating the repo

1. **Settle the inputs.** Agree the name, the description, the stack, and public or private with the user.
2. **Make it pass locally.** In the new directory, run `git init -b main`, `bin/setup`, `bin/lint --fix`, then `bin/ci`. `bin/ci` must pass before anything is pushed.
3. **Make the first commit.** Commit with the message `chore: start <name>`.
4. **Create the repo.** Run `gh repo create bottrall/<name> --public|--private --source . --push`. This first push is the only commit to `main` that doesn't go through a PR.

## GitHub settings

Apply these to the new repo. Each is a `gh api` call.

### Merging

Squash only, auto-merge on, branches deleted after merge, "update branch" offered, no wiki:

```sh
gh api -X PATCH repos/bottrall/<name> \
  -F allow_squash_merge=true -F allow_merge_commit=false -F allow_rebase_merge=false \
  -F allow_auto_merge=true -F delete_branch_on_merge=true -F allow_update_branch=true \
  -F has_wiki=false
```

### Actions

Workflows get a read-only token by default, and may open PRs (release-please needs this):

```sh
echo '{"default_workflow_permissions":"read","can_approve_pull_request_reviews":true}' |
  gh api -X PUT repos/bottrall/<name>/actions/permissions/workflow --input -
```

### Release environment

Only for repos that publish, meaning any workflow with `environment: release`. Create a `release` environment that only `main` can deploy to:

```sh
echo '{"deployment_branch_policy":{"protected_branches":false,"custom_branch_policies":true}}' |
  gh api -X PUT repos/bottrall/<name>/environments/release --input -
gh api -X POST repos/bottrall/<name>/environments/release/deployment-branch-policies -f name=main -f type=branch
```

### Ruleset

Public repos only: GitHub Free has no rulesets on private repos, and ignores auto-merge there. Create a ruleset named `main` on the default branch that:

- blocks deletion and force-pushes;
- requires a PR, squash-merged, with no required approvals;
- sets `require_extra_approval_for_unattributed_changes` to `false`.

```sh
gh api -X POST repos/bottrall/<name>/rulesets --input - <<'JSON'
{
  "name": "main",
  "target": "branch",
  "enforcement": "active",
  "conditions": { "ref_name": { "include": ["~DEFAULT_BRANCH"], "exclude": [] } },
  "rules": [
    { "type": "deletion" },
    { "type": "non_fast_forward" },
    {
      "type": "pull_request",
      "parameters": {
        "allowed_merge_methods": ["squash"],
        "dismiss_stale_reviews_on_push": false,
        "require_code_owner_review": false,
        "require_last_push_approval": false,
        "required_approving_review_count": 0,
        "required_review_thread_resolution": false,
        "require_extra_approval_for_unattributed_changes": false
      }
    }
  ]
}
JSON
```

### Required checks

Once the first PR's CI has run, require every check CI shows (`gh pr checks <n>`) plus `pr-title`. A required check must report on every push, which is why `pr-title` runs on `synchronize` as well as when the title changes. Add a rule to the ruleset with one `context` per check name: fetch the ruleset (`gh api repos/bottrall/<name>/rulesets/<id>`), add the rule below to its `rules`, and `PUT` it back. Whenever CI gains or renames a job, update the list.

```json
{
  "type": "required_status_checks",
  "parameters": {
    "strict_required_status_checks_policy": false,
    "do_not_enforce_on_create": false,
    "required_status_checks": [
      { "context": "lint" },
      { "context": "typecheck" },
      { "context": "pr-title" }
    ]
  }
}
```

## Dependencies

`renovate.json` extends `github>bottrall/workshop`, whose `default.json` holds the whole Renovate setup, and workshop's [`renovate.yml`](.github/workflows/renovate.yml) runs Renovate for every enrolled repo. When CI finishes on a Renovate branch, `deps.yml` hands it to workshop's fix workflow, which fixes and merges it. [`upkeep/README.md`](upkeep/README.md) explains how. In a web app with an API, updates that pass CI still merge, but the workflow can't fix one that fails: it installs dependencies only from lockfiles at the root.

To onboard a repo, ask the user to run this on their MacBook, from a clone of workshop, since it needs the App's credentials in `~/.config/bottrall-deps`:

```sh
upkeep/scripts/onboard.sh <name>
```

It sets the App's two secrets, opens a PR adding `renovate.json` and `.github/workflows/deps.yml`, and adds the repo to `RENOVATE_REPOSITORIES` on workshop. Pass the CI workflow's file name as a second argument if it isn't `ci.yml`.

## Releases

A project that publishes releases through release-please and `release.yml`:

- **Release PR.** Every push to `main` updates the release PR.
- **Publishing.** Merging the release PR tags the release. `release.yml` then builds it in an unprivileged job and publishes that exact file from the `release` environment. It doesn't re-run CI: the release PR's checks already passed. Publishing is a job in `release.yml`, not a workflow on the `release` event, because a release created with the default `GITHUB_TOKEN` doesn't trigger other workflows.
- **Lockfile.** A `lockfile` job runs `bundle lock` on the release PR, since release-please doesn't update the lockfile's checksums.
- **Trusted publisher.** Before the first release PR is merged, the user adds a pending trusted publisher on the registry it publishes to: repository `bottrall/<name>`, workflow `release.yml`, environment `release`. Ask them to, and wait for confirmation.
- **Don't rename.** A trusted publisher is tied to the workflow's file name and the environment, so renaming either stops publishing.
- **RubyGems owner.** RubyGems lets trusted publishing create a new gem only when the token exchange names the account that will own it, and no release of `rubygems/configure-rubygems-credentials` sends that `owner` yet. So `release.yml` exchanges the OIDC token itself, naming bottrall's RubyGems.org user ID.
- **Web apps.** A web app with an API publishes an image to GHCR instead, tagged with the version, and differs in three ways. One job builds and publishes, since Kamal does both in one command, and the app's own build runs inside Docker, where it can't see the workflow's token. There's no `release` environment, since GHCR takes that token rather than a trusted publisher. And there's no `lockfile` job, since no lockfile holds the version. See [Deploying a web app](#deploying-a-web-app) for what comes next.
- **CI on release PRs.** GitHub Actions opens the release PRs, which doesn't trigger CI. Close and reopen one to run its checks before merging.

## Deploying a web app

`bin/deploy` puts the latest release live, from any machine that can SSH to the server and is signed in to the GitHub and 1Password CLIs. It checks out that release, so the config matches the image, then has Kamal pull the image and switch over once `/api/up` answers. `bin/kamal` runs any other Kamal command: `bin/kamal rollback <version>` goes back to an earlier container, but doesn't undo a migration.

Before the first deploy, ask the user for:

- **A registry token**, a classic GitHub token limited to `read:packages`, saved in 1Password. `.kamal/secrets` reads it on each deploy, so no machine keeps a copy. A new secret goes there the same way, and under `env: secret:` in `config/deploy.yml`.
- **`SENTRY_AUTH_TOKEN`**, a Sentry organization token, as a secret on the repository. The release build uploads the web app's source maps with it, and without it stack traces stay minified.
- **`/srv/<name>`** on the server, owned by user and group 1000, which the container runs as. It holds the database, and a snapshot of it from before each of the last five releases. A snapshot isn't a backup: set that up separately.
- **A reverse proxy** on the server that handles TLS for the domain and passes requests to kamal-proxy at `127.0.0.1:8080`. Without one, set `ssl: true` and delete `run:` in `config/deploy.yml`, and kamal-proxy gets its own certificate, as long as the domain is reachable from the internet.
