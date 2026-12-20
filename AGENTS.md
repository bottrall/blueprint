# blueprint

The single source of bottrall's project conventions: the `rubocop-bottrall` gem (`packages/rubocop-bottrall/`), the `@bottrall/oxlint-config` npm package (`packages/oxlint-config/`), and the reference files (`references/`). [`SETUP.md`](SETUP.md) says how to set up a project, or check an existing one, the way the user wants it. This file covers working on blueprint itself. The conventions in [`references/common/AGENTS.md`](references/common/AGENTS.md), from Code style on, apply to this repo's own code too.

## Commands

Everything runs through `bin/`, never a tool directly. Each package also has its own `bin/` with the same names, run from inside the package; only `packages/rubocop-bottrall/` has `bin/typecheck`, and `bin/generate` for the gem's signatures. These scripts are blueprint's own: a repo's `bin/` starts from `references/ruby/bin/` or `references/typescript/bin/`.

| Script             | Does                                                                                                     |
| ------------------ | -------------------------------------------------------------------------------------------------------- |
| `bin/setup`        | installs both packages' dependencies                                                                     |
| `bin/test`         | runs both packages' tests                                                                                |
| `bin/lint [--fix]` | checks lint and formatting in both packages, and fails on an inline directive; `--fix` fixes what it can |
| `bin/typecheck`    | type-checks the gem                                                                                      |
| `bin/build`        | builds and verifies both packages                                                                        |
| `bin/check`        | fixes lint, type-checks the gem, then tests, in both packages: run it before calling a change done       |
| `bin/ci`           | runs what CI runs, without fixing anything, plus shellcheck: run it before you push                      |

## Setting up or checking a project

Follow [`SETUP.md`](SETUP.md). It lists the technologies, the reference files in `references/`, the GitHub settings, onboarding onto deps, releases, and what to compare when checking an existing repo.

## Changing blueprint

- **A rule** (a cop, an oxlint rule, a config setting): change the package and its README in one PR with a `feat:` or `fix:` title. release-please opens a release PR per package; merging it publishes. Repos then get the new version through deps' "linters and formatters" PR, where a rule that breaks their CI stops for review.
- **A repo that conflicts with a rule**: refactor the repo to fit the rule. That's the default: the rules exist to catch patterns we've decided are bad, so don't assume a repo's existing structure is right. An inline suppression (`rubocop:disable`, `steep:ignore`, `:nocov:`, `oxlint-disable`, a `@ts-` directive, a coverage ignore, `shellcheck disable`) is never allowed, and `bin/lint` fails on one. A config exemption in the repo (a cop's `Exclude:` or an `AllowedMethods` entry, `Enabled: false`, an oxlint override, a Steepfile `ignore`, a coverage exclude) is allowed only when the rule is genuinely wrong for that code, not merely inconvenient: keep it as narrow as it will go, and rare, with a comment beside it saying why, and review it in the PR that adds it. When a rule is wrong for every repo (its advice would break the code, or no good shape satisfies it anywhere), fix the rule in blueprint instead of exempting repo after repo.
- **A reference file** (`references/`): change it here. A reference is a starting point for a new repo and a source of ideas for existing ones: an existing repo picks a change up only when someone fans it out to it with a PR, adapting it to that repo. `references/common/AGENTS.md` holds only what no check enforces: when a rule starts enforcing something it says, delete that text.
- **Release PRs** are opened by GitHub Actions, which doesn't trigger CI on them. Close and reopen one to run its checks before merging.
- **Publishing** works as SETUP.md's [Releases](SETUP.md#releases) describes, with one release PR and one publish job per package. The trusted publishers on RubyGems and npm are tied to `release.yml` and the `release` environment, so renaming either stops publishing. npm's trusted publishing needs npm 11.5.1 or later.
