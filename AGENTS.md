# blueprint

The single source of bottrall's project conventions: the `rubocop-bottrall` gem (`ruby/`), the `@bottrall/oxlint-config` npm package (`typescript/`), the starter files (`templates/`) and the shared AGENTS.md text (`agents/`). [`SETUP.md`](SETUP.md) says how to set up a project, or check an existing one, the way the user wants it. This file covers working on blueprint itself. The shared rules in [`agents/`](agents/README.md) (code style, testing, comments, Ruby typing, making a change) apply to this repo's own code too.

## Commands

Everything runs through `bin/`, never a tool directly. Each package also has its own `bin/` with the same names, run from inside `ruby/` or `typescript/`; only `ruby/` has `bin/typecheck`, and `bin/generate` for the gem's signatures.

| Script             | Does                                                                                                                                                                                                         |
| ------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `bin/setup`        | installs both packages' dependencies                                                                                                                                                                         |
| `bin/test`         | runs both packages' tests, the Ruby starter's with `rakelib/` and `test/support/` gated at 100% branch coverage, then the starter `bin/` script tests, and fails on an inline directive outside the packages |
| `bin/lint [--fix]` | checks lint and formatting in both packages, then lints the Ruby starter with the in-repo cops, and fails on an inline directive anywhere in the repo; `--fix` fixes what it can in the packages             |
| `bin/typecheck`    | type-checks the gem                                                                                                                                                                                          |
| `bin/build`        | builds and verifies both packages                                                                                                                                                                            |
| `bin/check`        | fixes lint, type-checks the gem, then tests, in both packages: run it before calling a change done                                                                                                           |
| `bin/ci`           | runs what CI runs, without fixing anything, plus shellcheck: run it before you push                                                                                                                          |

## Setting up or checking a project

Follow [`SETUP.md`](SETUP.md). It lists the technologies, the starter files to copy from `templates/`, the GitHub settings, onboarding onto deps, releases, and what to compare when checking an existing repo.

## Changing blueprint

- **A rule** (a cop, an oxlint rule, a config setting): change the package, its README, and any `agents/` text that states it, in one PR with a `feat:` or `fix:` title. release-please opens a release PR per package; merging it publishes. Repos then get the new version through deps' "linters and formatters" PR, where a rule that breaks their CI stops for review.
- **A repo that conflicts with a rule**: refactor the repo to fit the rule. That's the default: the rules exist to catch patterns we've decided are bad, so don't assume a repo's existing structure is right. An inline suppression (`rubocop:disable`, `steep:ignore`, `:nocov:`, `oxlint-disable`, a `@ts-` directive, a coverage ignore, `shellcheck disable`) is never allowed, and `bin/lint` fails on one. A config exemption in the repo (a cop's `Exclude:` or an `AllowedMethods` entry, `Enabled: false`, an oxlint override, a Steepfile `ignore`, a coverage exclude) is allowed only when the rule is genuinely wrong for that code, not merely inconvenient: keep it as narrow as it will go, and rare, with a comment beside it saying why, and review it in the PR that adds it. When a rule is wrong for every repo (its advice would break the code, or no good shape satisfies it anywhere), fix the rule in blueprint instead of exempting repo after repo.
- **A starter file or a shared `bin/` script**: existing repos don't pick the change up by themselves. Copy it into the repos it affects with PRs. Keep the shared scripts byte-identical across repos, compatible with bash 3.2 (macOS), covered by `test/bin-scripts/`, and shellcheck-clean. Bash 3.2 treats a bare `"${array[@]}"` of an empty array as unbound under `set -u`, so expand an array that may be empty as `${array[@]+"${array[@]}"}`. `test/bin-scripts/run <filter>` runs only the tests whose names contain the filter. The Ruby starter's tests run in the ruby package's `bin/test`, gating `templates/ruby/rakelib/` and `templates/ruby/test/support/` at 100% branch coverage, since a repo's own run gates only its `lib/`: a branch no input reaches fails here before a repo copies it.
- **Shared AGENTS.md text** (`agents/`): the same. Repos carry it verbatim, so a change means a PR to each repo.
- **Release PRs** are opened by GitHub Actions, which doesn't trigger CI on them. Close and reopen one to run its checks before merging.
- **Publishing** works as SETUP.md's [Releases](SETUP.md#releases) describes, with one release PR and one publish job per package. The trusted publishers on RubyGems and npm are tied to `release.yml` and the `release` environment, so renaming either stops publishing. npm's trusted publishing needs npm 11.5.1 or later.
