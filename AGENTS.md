# workshop

The single source of bottrall's project conventions: the `rubocop-bottrall` gem (`packages/rubocop-bottrall/`), the `@bottrall/oxlint-config` npm package (`packages/oxlint-config/`), the reference files (`references/`), and the upkeep every enrolled repo runs on: the Renovate preset (`default.json`), the Renovate runner (`.github/workflows/renovate.yml`) and the fixer (`.github/workflows/fix.yml` and `upkeep/`, explained in [`upkeep/README.md`](upkeep/README.md)). [`SETUP.md`](SETUP.md) says how to set up a new project the way the user wants it. This file covers working on workshop itself. The conventions in [`references/common/AGENTS.md`](references/common/AGENTS.md), from Code style on, apply to this repo's own code too.

## Commands

Everything runs through `bin/`, never a tool directly. Each package also has its own `bin/` with the same names, run from inside the package; only `packages/rubocop-bottrall/` has `bin/typecheck`, and `bin/generate` for the gem's signatures. These scripts are workshop's own: a repo's `bin/` starts from `references/ruby/bin/` or `references/typescript/bin/`.

| Script             | Does                                                                                                     |
| ------------------ | -------------------------------------------------------------------------------------------------------- |
| `bin/setup`        | installs both packages' dependencies                                                                     |
| `bin/test`         | runs both packages' tests                                                                                |
| `bin/lint [--fix]` | checks lint and formatting in both packages, and fails on an inline directive; `--fix` fixes what it can |
| `bin/typecheck`    | type-checks the gem                                                                                      |
| `bin/build`        | builds and verifies both packages                                                                        |
| `bin/check`        | fixes lint, type-checks the gem, then tests, in both packages: run it before calling a change done       |
| `bin/ci`           | runs what CI runs, without fixing anything: run it before you push                                       |

## Setting up a project

Follow [`SETUP.md`](SETUP.md). It lists the technologies, the reference files in `references/`, the GitHub settings, onboarding onto Renovate, and releases.

## Testing

Test only our own code, never a third party's. In the lint packages that means the `bottrall/*` rules, the `Bottrall/*` cops and the plugins and helpers around them: never a rule or cop from oxlint, RuboCop or one of their plugins, nor that a shared config turns one on.

## Changing workshop

- **A rule** (a cop, an oxlint rule, a config setting): change the package and its README in one PR with a `feat:` or `fix:` title. release-please opens a release PR per package; merging it publishes. Repos then get the new version through Renovate's "linters and formatters" PR, where a rule that breaks their CI stops for review.
- **A repo that conflicts with a rule**: refactor the repo to fit the rule. That's the default: the rules exist to catch patterns we've decided are bad, so don't assume a repo's existing structure is right. An inline suppression (`rubocop:disable`, `steep:ignore`, `:nocov:`, `oxlint-disable`, a `@ts-` directive, a coverage ignore) is never allowed, and `bin/lint` fails on one. A config exemption in the repo (a cop's `Exclude:` or an `AllowedMethods` entry, `Enabled: false`, an oxlint override, a Steepfile `ignore`, a coverage exclude) is allowed only when the rule is genuinely wrong for that code, not merely inconvenient: keep it as narrow as it will go, and rare, with a comment beside it saying why, and review it in the PR that adds it. When a rule is wrong for every repo (its advice would break the code, or no good shape satisfies it anywhere), fix the rule in workshop instead of exempting repo after repo.
- **A reference file** (`references/`): change it here. A reference is a starting point for a new repo and a source of ideas for existing ones: an existing repo picks a change up only when someone fans it out to it with a PR, adapting it to that repo. `references/common/AGENTS.md` holds only what no check enforces: when a rule starts enforcing something it says, delete that text.
- **Upkeep** (`default.json`, `upkeep/`, `fix.yml`, `renovate.yml`): every enrolled repo reads the preset and runs `fix.yml` straight from `main`, so a change reaches them all on merge, with no release. Renovate's Actions updates in this repo wait for review for the same reason. The fixer refuses patches to `.github/`, `upkeep/` and `default.json`, so it can't change itself.
- **Release PRs** are opened by GitHub Actions, which doesn't trigger CI on them. Close and reopen one to run its checks before merging.
- **Publishing** works as SETUP.md's [Releases](SETUP.md#releases) describes, with one release PR and one publish job per package. The trusted publishers on RubyGems and npm are tied to `release.yml` and the `release` environment, so renaming either stops publishing. npm's trusted publishing needs npm 11.5.1 or later.
