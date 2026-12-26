# workshop

The single source of bottrall's project conventions: the `rubocop-bottrall` gem (`packages/rubocop-bottrall/`), the `@bottrall/oxlint-config` npm package (`packages/oxlint-config/`), the reference files (`references/`), and the upkeep every enrolled repo runs on: the Renovate preset (`default.json`), the Renovate runner (`.github/workflows/renovate.yml`) and the fixer (`.github/workflows/fix.yml` and `upkeep/`, explained in [`upkeep/README.md`](upkeep/README.md)). [`SETUP.md`](SETUP.md) says how to set up a new project the way the user wants it. This file covers working on workshop itself. Everything from [Code style](#code-style) on is the same text as in [`references/common/AGENTS.md`](references/common/AGENTS.md): change both together.

## Commands

Everything runs through `bin/`, never a tool directly. Each package also has its own `bin/` with the same names, run from inside the package; only `packages/rubocop-bottrall/` has `bin/typecheck`, and `bin/generate` for the gem's signatures. `upkeep/` has its own `bin/lint`, `bin/typecheck`, `bin/test`, `bin/check` and `bin/ci`, which run on the gem's bundle. These scripts are workshop's own: a repo's `bin/` starts from `references/ruby/bin/` or `references/typescript/bin/`, and in a web app with an API, the root's starts from `references/web-app/bin/`.

| Script             | Does                                                                                                     |
| ------------------ | -------------------------------------------------------------------------------------------------------- |
| `bin/setup`        | installs both packages' dependencies                                                                     |
| `bin/test`         | runs both packages' tests and upkeep's                                                                   |
| `bin/lint [--fix]` | checks lint, formatting and inline directives in both packages and `upkeep/`; `--fix` fixes what it can  |
| `bin/typecheck`    | type-checks the gem and upkeep                                                                           |
| `bin/build`        | builds and verifies both packages                                                                        |
| `bin/check`        | fixes lint, type-checks the gem and upkeep, then tests everything: run it before calling a change done   |
| `bin/ci`           | runs what CI runs, without fixing anything: run it before you push                                       |

## Setting up a project

Follow [`SETUP.md`](SETUP.md). It lists the technologies, the reference files in `references/`, the GitHub settings, onboarding onto Renovate, and releases.

## Changing workshop

- **A rule** (a cop, an oxlint rule, a config setting): change the package and its README in one PR with a `feat:` or `fix:` title. release-please opens a release PR per package; merging it publishes. Repos then get the new version through Renovate's "linters and formatters" PR, where a rule that breaks their CI stops for review.
- **A repo that conflicts with a rule**: refactor the repo to fit the rule. That's the default: the rules exist to catch patterns we've decided are bad, so don't assume a repo's existing structure is right. An inline suppression (`rubocop:disable`, `steep:ignore`, `:nocov:`, `oxlint-disable`, `shellcheck disable`, a `@ts-` directive, a coverage ignore) is never allowed, and `bin/lint` fails on one. A config exemption in the repo (a cop's `Exclude:` or an `AllowedMethods` entry, `Enabled: false`, an oxlint override, a Steepfile `ignore`, a coverage exclude) is allowed only when the rule is genuinely wrong for that code, not merely inconvenient: keep it as narrow as it will go, and rare, with a comment beside it saying why, and review it in the PR that adds it. When a rule is wrong for every repo (its advice would break the code, or no good shape satisfies it anywhere), fix the rule in workshop instead of exempting repo after repo.
- **A reference file** (`references/`): change it here. A reference is a starting point for a new repo and a source of ideas for existing ones: an existing repo picks a change up only when someone fans it out to it with a PR, adapting it to that repo. `references/common/AGENTS.md` holds only what no check enforces: when a rule starts enforcing something it says, delete that text, here too.
- **Upkeep** (`default.json`, `upkeep/`, `fix.yml`, `renovate.yml`): every enrolled repo reads the preset and runs `fix.yml` straight from `main`, so a change reaches them all on merge, with no release. Renovate's Actions updates in this repo wait for review for the same reason. The fixer refuses patches to `.github/`, `upkeep/` and `default.json`, so it can't change itself.
- **Release PRs** are opened by GitHub Actions, which doesn't trigger CI on them. Close and reopen one to run its checks before merging.
- **Publishing** works as SETUP.md's [Releases](SETUP.md#releases) describes, with one release PR and one publish job per package. The trusted publishers on RubyGems and npm are tied to `release.yml` and the `release` environment, so renaming either stops publishing. npm's trusted publishing needs npm 11.5.1 or later.

## Code style

- Prefer functional style: enumerable / array methods (`map`, `filter`, etc.) over manual loops for building a value.
- Favor immutability: return new values rather than mutating arguments.
- Write pure functions where possible; isolate side effects (I/O, DB, network) behind clear boundaries.
- Use a class only when an instance has identity, lifecycle, or mutable state. Otherwise use a module of pure functions.
- Don't use thrown exceptions for control flow: return an explicit result type, or follow the pattern this repo already uses. Reserve `throw` / `raise` for truly exceptional circumstances: programmer errors, unrecoverable state, framework-level boundaries.
- Fit the code to the rule. When a lint rule or type check fails, restructure the code until it passes. A config exemption is only for code the rule is genuinely wrong about: keep it narrow and rare, and put a comment beside it saying why.
- Ruby idioms: use `partition` rather than `any?` plus `reject`. Inline a single-use constant unless its name explains something. Extract a `let` once it has two users.

### Dependency injection

Don't construct or reach for collaborators inside a function or class: accept them as constructor or function parameters, typed as the **smallest interface** that captures what the function actually uses (`Emailer` with a `send` method, not `SendgridEmailService` with its 40-method API). Wire concrete implementations at the **application edge**: `main`, the entry point, a composition root. Take the field you read, not the record that holds it.

**Smell:** a long parameter list is a sign the unit does too much. Treat it as a question, not a limit: when you add a parameter to a list that's already long, or meet one, work out why it grew. Usually some parameters are only passed through to another call, different parts of the body use different groups of them, or callers always pass some together. Fix the cause: split the unit by responsibility, pass the collaborator that owns the passed-through values, or, if callers already treat a group as one thing, name it as a real concept. Never hide the count in a hash, a `Data` bag or `**options` that exists only to carry the parameters.

**Exempt:** framework globals that ship first-class test seams, such as Rails `ActiveRecord` (`User.find`, `user.save`), `ActionMailer` (`UserMailer.welcome(user).deliver_later`) and `ActiveJob`. The test database, `ActionMailer::TestHelper`, and `perform_enqueued_jobs` already provide the seam DI exists to create, so calling them in place costs none of the testability or swappability the rule protects. The rule still binds collaborators that lack such a seam: third-party clients (`Stripe::Client`, an HTTP or S3 SDK) and this repo's own service objects. Inject those.

## Testing

- Test only our own code, never a third party's: not how a library, framework or tool behaves, nor that our config turns one of its features on.
- Only test what can change. Static code (generated files, constants, trivial accessors) gets at most a smoke test. Generated code is pinned at its generator: test the generator, not each generated output.
- A test that pins a why is a last resort, for when a better name and a better design can't make the code obvious. It's for a fact outside the code that a change could break unseen, such as a caller that relies on the behaviour, and its name states that fact ("keeps in-flight handlers running after the input ends, because embedders rely on it"). Every other test name states the behaviour only.
- A test file tests only the concerns of the unit it's mapped to. If testing X requires driving Y's entry point, either the behaviour belongs in X's own file with collaborators injected, or Y's file is covering for a missing X test. A behaviour belongs to the unit whose contract it is, even when observing it means calling through an object that unit returns. A composer's tests assert the composer's outcomes only, never a collaborator's branches, which are pinned in the collaborator's own file.
- Inside a `describe`, refusals and early returns come first, in the order the code checks them, then the main path, then whole-result tests. Put a new test where its branch sits, not at the end. In Ruby, `bin/ci` prints the order a `describe`'s tests should follow when they differ.
- A branch no input can reach is dead: delete it rather than contrive a test for it.
- A test must fail when you delete the branch it covers: build the input so every earlier guard passes, and give each operand of `a && b` a test where it alone decides.
- When you move behaviour into a new unit, move its tests in the same commit; the old caller keeps one test showing it's wired up.
- In Ruby, to check an error's message, use `assert_raises_with_message`.
- To replace a collaborator in a test, pass the unit a fake through the parameters it already takes its collaborators by.

## Ruby typing

- Constants and `attr_reader`s rbs-inline can't infer take a trailing `#: Type` on the same line; one on the line above is ignored.
- Declare an interface only when different objects satisfy it (two or more implementers, or a contract a consumer implements) or when a boundary forbids naming the one class. When only one class is ever passed, annotate that class; a test fake is not a second implementer. In Ruby, the "smallest interface" from Code style is the concrete class until this two-implementer test passes.
- A `Data` record keeps its own file when its owner has no methods to hold it.
- `sig/manual/` mirrors `lib/` for hand-written signatures rbs-inline can't generate: interfaces, the `extend self` re-declaration every `extend self` module needs (rbs-inline drops `extend self`), and a constant assigned under its namespace without reopening it, such as `version.rb`'s `Riffer::Rig::VERSION = '0.1.0'` (`VERSION: String` inside `module Riffer::Rig`, or `class` for a class namespace). A type alias may instead be declared inline with `# @rbs!` beside the code that uses it. It also declares any stdlib or other gem's type that a shipped signature names and the stdlib and collection signatures don't declare: an interface of the methods used, or an empty module when the signature `extend`s or `include`s that module, in the file of the namespace whose code uses it.
- `sig/_private/` holds stubs for the other gaps in stdlib and third-party signatures, the ones only method bodies use, one file per gem or library (`open3.rbs`). Check the gem's own RBS and gem_rbs_collection before writing one, and delete the stub once real signatures exist. RBS skips `_`-prefixed directories in library mode, so the stubs never reach projects that install this one.

## Comments and documentation

Code should be obvious on its own. When it isn't, fix the code: first a better name, so it says what a thing is or does; then a better design, because code that needs explaining is often a design smell, such as a fact kept in two places, a hidden dependency, or a function doing two things. Only when neither can carry it is a why pinned in a test (see Testing).

The one comment allowed in code documents a workaround for an actual issue in a third party we don't control: a bug, limitation or quirk in a library, API, browser or tool. No name or design of ours can carry that why. Say why the workaround is needed and link the URL of the issue, or of the page that documents the behaviour, never a homepage or general docs. Delete the comment with the workaround once the issue is fixed.

Documentation lives in the guides, not in comments. What a signature can't express (what a method raises, ordering guarantees, what an implementer must honour) is documented there.

## Making a change

Judgement calls no check can decide. Read them before you write and again before you hand back.

- Before adding a constant, regex, formula or helper, search for one that already exists and reuse it. Before writing a loop or helper over a core type or a gem's objects, check for a built-in that does the job.
- Write only what this change uses: no hook, option or config entry for something that doesn't exist yet.
- When you branch on a value a library defines (an RBS type, a parser node), handle every variant, or send it to the documented "unsupported" result.
- Rescue only the failures you expect, by naming their classes; anything else propagates. Never `rescue StandardError` or a bare `rescue` to keep a contract.
- Don't add a fallback (`|| {}`, `&.`, a default) for a case no real input reaches; use `fetch` so a broken assumption fails loudly.
- Docs describe the code as it is: when behaviour changes, make every sentence about it in the README and guides match. What changed and how to upgrade go in the PR title and body, never in a README, guide or comment. A breaking change gets a `!` in its title and a `BREAKING CHANGE:` footer saying what users must do.
- When a review finds a bug, fix its class: search for the same shape and test each instance.
- A follow-up you mention in a PR body is an issue you file before merging.
