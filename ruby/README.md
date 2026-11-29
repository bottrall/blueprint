# rubocop-bottrall

The shared Ruby style for bottrall projects, as a [RuboCop](https://rubocop.org) plugin. One gem brings:

- `config/base.yml`: the shared style (new cops enabled, one-argument-per-line layout, `Metrics` off except `Metrics/BlockNesting`, compact class nesting, `extend_self` modules, no all-static classes via `Style/StaticClass`, `Performance/SelectMap` on, `case`/`when` for two branches on one value via `Style/CaseLikeIf`, no comments in an empty `rescue` via `Lint/SuppressedException`, one assertion per Minitest test), with [rubocop-minitest](https://github.com/rubocop/rubocop-minitest), [rubocop-performance](https://github.com/rubocop/rubocop-performance) and [rubocop-rake](https://github.com/rubocop/rubocop-rake) as dependencies and plugins.
- `config/rbs-inline.yml`: lets `Layout/LeadingCommentSpace` and `Layout/LineLength` accept [rbs-inline](https://github.com/soutaro/rbs-inline) annotations.
- Seven cops in the `Bottrall/` department:
  - `Bottrall/DataDefine`: `Data.define` only in the one shape rbs-inline and Steep type: written `Data.define` (rbs-inline doesn't recognise `::Data`), assigned to a bare constant in its owner's class or module body (not `Owner::Name =`, a local, an inline `Data.define(...).new` or the top level), symbol members only, each in `lib/` on a line of its own strictly between the assignment's first and last lines with a trailing `#: Type` (tests aren't run through rbs-inline), and no block. It also flags, in the same file, a record reopened with `class Name` or given behaviour through `class_eval`, `include` / `extend` / `prepend` or `define_method`, and every `Struct.new`. Anything more is a plain class: frozen when nothing changes, with typed readers and a typed `initialize`.
  - `Bottrall/MultipleAssertions`: a test makes at most `Max` assertions (default 1). It checks `it`, `test` and `specify` blocks wherever they are, as well as `def test_*` methods, so specs written with a top-level `describe` are covered; `Minitest/MultipleAssertions` only looks inside `*Test` classes, so `config/base.yml` turns it off. Only checks test files.
  - `Bottrall/NoArgumentMutation`: return a new value rather than mutating an argument. Flags a method calling a mutating method on one of its own parameters (`<<`, `[]=`, `append`, `clear`, `concat`, `delete`, `fill`, `insert`, `pop`, `prepend`, `push`, `replace`, `shift`, `unshift`, `update`, or any bang method such as `merge!` or `sort!`), assigning to one of its indexes with an operator (`x[k] ||= v`), or freezing it (`@x = x.freeze`). A reference a reassignment may reach (`x = x.dup`) and `*rest` / `**options` parameters, which Ruby builds afresh on every call, are left alone.
  - `Bottrall/NoInheritance`: compose instead of inheriting. A superclass is allowed only when it's listed in `AllowedParents`, its name ends in `Error`, or it's a core class that is `Exception` or a `StandardError` descendant.
  - `Bottrall/NoMocking`: no `stub`, no `Minitest::Mock`, and (for code under `OwnedNamespaces`) no methods patched in with `define_singleton_method` / `define_method`. Inject a real lightweight fake instead. Only checks test files (`**/test/**/*`, `**/*_test.rb`).
  - `Bottrall/RbsInlineForm`: every method in `lib/` is annotated in the [rbs-inline](https://github.com/soutaro/rbs-inline) form it reads: one `# @rbs name: Type` per parameter (`*rest`, `**opts` and `&block` with their sigils, an anonymous one by its sigil alone) and `# @rbs return: Type`, never a `#:` method type. The whole-method `# @rbs (...) -> Type` is allowed only for a generic method (`# @rbs [T] ...`) or one with a `_`-named parameter, whose tag rbs-inline ignores. It also flags a tag naming a parameter the method doesn't have (a bare `# @rbs &:` is fine on a method that yields) and a parameter named `as`, `in`, `out`, `return`, `self`, `unchecked` or `yields`, which rbs-inline reads in a tag as an RBS keyword. A method marked `# @rbs skip` isn't checked, and one marked `# @rbs override` needs no tags. Only checks `lib/`, outside `test/`.
  - `Bottrall/RequireDisableReason`: every `rubocop:disable` / `rubocop:todo` ends with `-- <reason>`.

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

`inherit_mode: merge: [Exclude]` adds your own `AllCops: Exclude` entries to the shared ones (`bin/`, `vendor/`, `sig/`, `pkg/`, `tmp/`, `.claude/`, `node_modules/`) instead of replacing them.

### Configuring the cops

`Bottrall/NoInheritance` allows no parents beyond errors until you list your framework-mandated ones, by fully qualified constant name:

```yaml
Bottrall/NoInheritance:
  AllowedParents:
    - ApplicationRecord
    - ApplicationController
```

For a one-off parent, use a scoped disable with a reason instead: `# rubocop:disable Bottrall/NoInheritance -- <reason>`.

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

## Development

| Command | What it does |
|---|---|
| `bin/setup` | Install dependencies |
| `bin/test [paths] [minitest flags]` | Run the tests |
| `bin/lint [--fix] [paths]` | Lint the gem with its own plugin and `config/base.yml` |
| `bin/build` | Build the gem into `pkg/`, install it into an empty `GEM_HOME`, and check it loads |
| `bin/check` | `bin/lint --fix`, then `bin/test` |
| `bin/ci` | Exactly what CI runs: tests, lint, build |

## Contributing

Bug reports and pull requests are welcome at https://github.com/bottrall/blueprint.

## License

Released under the [MIT License](LICENSE).
