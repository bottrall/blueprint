# rubocop-bottrall

The shared Ruby style for bottrall projects, as a [RuboCop](https://rubocop.org) plugin. One gem brings:

- `config/base.yml`: the shared style (new cops enabled, one-argument-per-line layout, `Metrics` off except `Metrics/BlockNesting`, compact class nesting, `extend_self` modules, no all-static classes via `Style/StaticClass`, `Performance/SelectMap` on (rubocop-performance ships it disabled, so `NewCops: enable` doesn't reach it), `case`/`when` for two branches on one value via `Style/CaseLikeIf`, no comments in an empty `rescue` via `Lint/SuppressedException`, no `rubocop:disable` or `rubocop:todo` directives via `Style/DisableCopsWithinSourceCodeDirective`, one assertion per Minitest test), with [rubocop-minitest](https://github.com/rubocop/rubocop-minitest), [rubocop-performance](https://github.com/rubocop/rubocop-performance) and [rubocop-rake](https://github.com/rubocop/rubocop-rake) as dependencies and plugins.
- `config/rbs-inline.yml`: lets `Layout/LeadingCommentSpace` and `Layout/LineLength` accept [rbs-inline](https://github.com/soutaro/rbs-inline) annotations.
- Twelve cops in the `Bottrall/` department:
  - `Bottrall/AmbientState`: no process-wide state read in a method body (`Time.now`, `Date.today`, `ENV`, `ObjectSpace` and its methods such as `ObjectSpace.each_object`, and global variables such as `$stdout` and `$stderr`): read it at the entry point and pass it in. A class under `ObjectSpace`, such as `ObjectSpace::WeakKeyMap`, holds no process-wide state and isn't flagged. A parameter's default value may read it (`def call(now: Time.now)`), and so may the files listed in `EntryPoints`. Only checks `lib/` (`**/lib/**/*`).
  - `Bottrall/DataDefine`: `Data.define` only in the one shape rbs-inline and Steep type: written `Data.define` (rbs-inline doesn't recognise `::Data`), assigned to a bare constant in its owner's class or module body (not `Owner::Name =`, a local, an inline `Data.define(...).new` or the top level), symbol members only, each in `lib/` on a line of its own strictly between the assignment's first and last lines with a trailing `#: Type` (tests aren't run through rbs-inline), and no block. A `Data` record is never a namespace: a record and the records it holds go under a module, each a bare constant in its body (`module Shop::Orders; Order = Data.define(...); Line = Data.define(...); end`). The offence for `Owner::Name =`, and for a record reopened in the same file to hold a `Data.define`, says so instead of offering a plain class. It also flags, in the same file, a record reopened with `class Name` or given behaviour through `class_eval`, `include` / `extend` / `prepend` or `define_method`, and every `Struct.new`. Each `Data.define` gets one offence that names everything wrong with it, every untyped member included. Anything more is a plain class: frozen when nothing changes, with typed readers and a typed `initialize`.
  - `Bottrall/DescribeSigil`: a test file's `describe '.method'` and `describe '#method'` blocks use the sigil its source gives the method, classified and mapped as for `Bottrall/TestOrder`: `'.x'` for a class or module method, `'#x'` for an instance method. It flags a `describe` whose name the source doesn't define when the same method with the other sigil is defined, and the offence names the sigil to write.
  - `Bottrall/EnumeratorShapes`: idioms core RuboCop misses (`Style/RedundantEach` and `Lint/RedundantWithIndex` cover the rest). Map with an index through `map.with_index(n)` rather than `each_with_index.map` or `each.with_index(n).map`, which it autocorrects; join arrays with `+` (`a + b`) rather than splatting two or more of them into a literal (`[*a, *b]`), leaving alone a splatted literal such as a range and a splatted conditional (`*(x if c)`, `*(c ? x : y)`), whose value may not be an array; and build a one-element array with a conditional (`c ? [] : [x]`) rather than compacting it (`[x].compact`). Steep types a splat literal from the method's declared return type but not `a + b` or `c ? [] : [x]`, so a rewrite can need a `#: Array[...]` annotation, or one on an empty `[]` (`Ruby::UnannotatedEmptyCollection`): that's the cost of the rule, not a smell.
  - `Bottrall/MultipleAssertions`: a test makes at most `Max` assertions (default 1). It checks `it`, `test` and `specify` blocks wherever they are, as well as `def test_*` methods, so specs written with a top-level `describe` are covered; `Minitest/MultipleAssertions` only looks inside `*Test` classes, so `config/base.yml` turns it off. Only checks test files.
  - `Bottrall/NoArgumentMutation`: return a new value rather than mutating an argument. Flags a method calling a mutating method on one of its own parameters (`<<`, `[]=`, `append`, `clear`, `concat`, `delete`, `fill`, `insert`, `pop`, `prepend`, `push`, `replace`, `shift`, `unshift`, or any bang method such as `merge!` or `sort!`), assigning to one of its indexes with an operator (`x[k] ||= v`), or freezing it (`@x = x.freeze`). A reference a reassignment may reach (`x = x.dup`) and `*rest` / `**options` parameters, which Ruby builds afresh on every call, are left alone.
  - `Bottrall/NoComments`: no comments, in any file, except machine instructions and license notices: magic comments (`frozen_string_literal`, `encoding`, `rbs_inline` and the others RuboCop knows), the shebang, rbs-inline's `#:`, `#[...]` and `#|` annotations, `# @rbs` and Steep's `# @dynamic`, `# @type` and `# @implements` tags, the indented and blank lines that continue an annotation (an `@rbs!` body, a multi-line `#:` method type), a release-please marker standing alone in its comment (`# x-release-please-version`, `# x-release-please-start-version` … `# x-release-please-end`, and the `major`, `minor` and `patch` forms), and a line starting with `SPDX-License-Identifier:` or `Copyright`. A directive that switches a check off (`rubocop:`, `steep:` or `simplecov:`, or `:nocov:`) is reported like any other comment. Delete the comment and make the code obvious: rename what's unclear, or redesign what needs explaining. Pin a why in a test only as a last resort.
  - `Bottrall/NoInheritance`: compose instead of inheriting. A superclass is allowed only when it's listed in `AllowedParents`, its name ends in `Error`, or it's a core class that is `Exception` or a `StandardError` descendant.
  - `Bottrall/NoMocking`: no `stub`, no `Minitest::Mock`, and (for code under `OwnedNamespaces`) no methods patched in with `define_singleton_method` / `define_method`. Inject a real lightweight fake instead. Only checks test files (`**/test/**/*`, `**/*_test.rb`).
  - `Bottrall/RbsInlineForm`: every method in `lib/` is annotated in the [rbs-inline](https://github.com/soutaro/rbs-inline) form it reads: one `# @rbs name: Type` per parameter (`*rest`, `**opts` and `&block` with their sigils, an anonymous one by its sigil alone) and `# @rbs return: Type`, never a `#:` method type. The whole-method `# @rbs (...) -> Type` is allowed only for a generic method (`# @rbs [T] ...`), an overloaded one (a `|` between method types, on the line or starting a continuation line below it, as in `# @rbs () { (R) -> void } -> self | () -> Enumerator[R, self]`), or one with a `_`-named parameter, whose tag rbs-inline ignores. It also flags a tag naming a parameter the method doesn't have (a bare `# @rbs &:` is fine on a method that yields) and a parameter named `as`, `in`, `out`, `return`, `self`, `unchecked` or `yields`, which rbs-inline reads in a tag as an RBS keyword. A method marked `# @rbs skip` isn't checked, and one marked `# @rbs override` needs no tags. Only checks `lib/`, outside `test/`.
  - `Bottrall/RequireTestFile`: a file in `lib/` (`**/lib/**/*.rb`) that defines a method (`def x` or `def self.x`) has a test file, mapped as for `Bottrall/TestOrder`: `lib/x/y.rb` is tested by `test/x/y_test.rb`, beside the same `lib/`. A file that only holds constants, `Data.define` records, `require`s and module or class declarations is exempt, and so is a file in a `lib/` inside a `test/` directory of the project (`test/fixtures/x/lib/y.rb`), which holds fixtures. The offence names the test file to add.
  - `Bottrall/TestOrder`: a test file's `describe '#method'` and `describe '.method'` blocks follow the order its source defines those methods in. The source of `test/x/y_test.rb` is `lib/x/y.rb`, beside the same `test/` directory, so `skyward-orm/test/…` maps to `skyward-orm/lib/…`; a test file with no source is skipped. A `def self.x`, a `def x` inside `class << self`, or a `def x` in a module that `extend self`s, is `.x`; any other `def` is `#x`. A `describe` that names no method in the source is ignored.

Requires RuboCop 1.72 or later (the plugin system) and Ruby 3.3 or later.

## Usage

Add the gem to your `Gemfile`:

```ruby
gem 'rubocop-bottrall', require: false
```

Then point `.rubocop.yml` at it:

```yaml
plugins:
  - rubocop-bottrall

inherit_gem:
  rubocop-bottrall:
    - config/base.yml
    - config/rbs-inline.yml # only if the project writes rbs-inline annotations

inherit_mode:
  merge:
    - Exclude
```

`inherit_mode: merge: [Exclude]` adds your own `AllCops: Exclude` entries to the shared ones (`vendor/`, `sig/`, `pkg/`, `tmp/`, `.claude/`, `node_modules/`) instead of replacing them. `bin/` and `exe/` aren't excluded, so the Ruby scripts there, which RuboCop finds by their shebang, are linted.

### Configuring the cops

`Bottrall/AmbientState` lets the files listed in `EntryPoints`, as globs, read process-wide state, because that's where it's read and passed in:

```yaml
Bottrall/AmbientState:
  EntryPoints:
    - lib/my_gem/cli.rb
```

`Bottrall/NoInheritance` allows no parents beyond errors until you list your framework-mandated ones, by fully qualified constant name:

```yaml
Bottrall/NoInheritance:
  AllowedParents:
    - ApplicationRecord
    - ApplicationController
```

`Bottrall/NoMocking` flags `stub` and `Minitest::Mock` everywhere. To also flag methods patched onto your own code (`MyGem::Client.define_singleton_method(...)`, `MyGem::Client.singleton_class.define_method(...)`, or `define_singleton_method` on a local built from `MyGem::...` in the same test), list the namespaces you own:

```yaml
Bottrall/NoMocking:
  OwnedNamespaces:
    - MyGem
```

`Bottrall/RbsInlineForm` is on for every project. One that doesn't write rbs-inline annotations turns it off:

```yaml
Bottrall/RbsInlineForm:
  Enabled: false
```

### Mapping tests to sources

`require 'rubocop/bottrall/test_paths'` loads `RuboCop::Bottrall::TestPaths` without loading RuboCop, so a test run can map files the way the cops do: `.source_path('skyward-orm/test/x/y_test.rb')` is `'skyward-orm/lib/x/y.rb'`, `.test_path('lib/x/y.rb')` is `'test/x/y_test.rb'`, and each returns `nil` for a path that isn't a test or a source. The Ruby reference's test-order report ([`test/support/test_order.rb`](../../references/ruby/test/support/test_order.rb)) uses it.

## Development

| Command                    | What it does                                                                                                                              |
| -------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------- |
| `bin/setup`                | Install dependencies and the gems' RBS signatures                                                                                         |
| `bin/test [paths]`         | Run the gem's tests; pass files to run only those                                                                                         |
| `bin/lint [--fix] [paths]` | Lint the gem with its own plugin, `config/base.yml` and `config/rbs-inline.yml`, with disable comments ignored; `--fix` fixes what it can |
| `bin/typecheck`            | Check `sig/` and the RBS collection are current, lint `sig/`, then type-check `lib/` with Steep                                           |
| `bin/generate`             | Regenerate `sig/generated` from the rbs-inline annotations in `lib/`                                                                      |
| `bin/build`                | Build the gem into `pkg/`, install it into an empty `GEM_HOME`, and check it loads                                                        |
| `bin/check`                | `bin/lint --fix`, then `bin/typecheck`, then `bin/test`                                                                                   |
| `bin/ci`                   | Exactly what CI runs: tests, lint, typecheck, build                                                                                       |

## Contributing

Bug reports and pull requests are welcome at https://github.com/bottrall/blueprint.

## License

Released under the [MIT License](LICENSE).
