# @bottrall/oxlint-config

Shared [oxlint](https://oxc.rs/docs/guide/usage/linter) configs, custom oxlint rules and a shared `tsconfig` for bottrall's JavaScript and TypeScript projects.

| Export              | What it is                                                                                                                                                                                                                                                                                                                                 |
| ------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `oxlint/base.json`  | What every JS/TS repo gets: the correctness, suspicious, pedantic, perf and style categories at `error`, every rule oxlint has from unicorn's `unopinionated` preset, a few more `restriction` rules, every `@ts-` directive comment banned, the core, import, unicorn and TypeScript rule settings, and the universal `bottrall/*` rules. |
| `oxlint/app.json`   | `base.json` plus what a React + Tailwind app gets: the React and React Compiler rules, the Tailwind rules, and the vitest / Testing Library / jest-dom rules for `*.test.ts(x)` files.                                                                                                                                                     |
| `plugin`            | The oxlint JS plugin (`bottrall`) that defines the custom rules below. Both configs load it for you.                                                                                                                                                                                                                                       |
| `tsconfig/app.json` | Shared `compilerOptions` for a React app (strict, `noUncheckedIndexedAccess`, `verbatimModuleSyntax`, bundler resolution, React JSX).                                                                                                                                                                                                      |

## A plain JS/TS repo

```sh
pnpm add -D @bottrall/oxlint-config oxlint oxfmt
```

`.oxlintrc.json`:

```json
{
  "$schema": "./node_modules/oxlint/configuration_schema.json",
  "extends": ["./node_modules/@bottrall/oxlint-config/oxlint/base.json"],
  "plugins": [],
  "ignorePatterns": ["node_modules/**"]
}
```

`"plugins": []` matters: without it oxlint adds its default plugins (including `oxc`) on top of the shared ones. `ignorePatterns` is yours because `extends` does not carry it (see [What `extends` carries](#what-extends-carries)).

`base.json` enables the `import` plugin and requires a type-only import to be its own top-level `import type { B } from "m"`, beside `import { a } from "m"` when the module also gives values (`consistent-type-specifier-style` set to `prefer-top-level`, and `no-duplicate-imports` set to allow separate type imports). An inline `import { type B } from "m"` is reported: under the shared tsconfig's `verbatimModuleSyntax` it compiles to a runtime `import {} from "m"`, which loads the module for nothing. It turns off its rules that fight named exports (`exports-last`, `group-exports`, `no-named-export`, `prefer-default-export`), the default exports a tool's config or plugin API requires (`no-anonymous-default-export`), `node:` imports (`no-nodejs-modules`), side-effect imports such as a stylesheet or `@testing-library/jest-dom/vitest` (`no-unassigned-import`), namespace imports such as `import * as z from "zod"` (`no-namespace`) and a cap on imports per file (`max-dependencies`). The plugin's other rules in the enabled categories stay on, among them `first`, `newline-after-import`, `no-duplicates`, `no-mutable-exports`, `no-named-as-default`, `no-named-as-default-member` and `no-self-import`.

`.oxfmtrc.json` (oxfmt has no `extends`, so this is copied, not shared):

```json
{
  "$schema": "./node_modules/oxfmt/configuration_schema.json",
  "ignorePatterns": ["node_modules/**", "pnpm-lock.yaml"],
  "sortImports": { "sortSideEffects": true }
}
```

## A React app

```sh
pnpm add -D @bottrall/oxlint-config oxlint oxfmt \
  eslint-plugin-better-tailwindcss eslint-plugin-testing-library eslint-plugin-jest-dom
```

The three `eslint-plugin-*` packages are optional peer dependencies: `app.json` loads them, `base.json` does not, so plain repos never install them.

`.oxlintrc.json` — two values are yours to set: the Tailwind `entryPoint` (the stylesheet that imports Tailwind) and the override's `files` (your source files, not configs, scripts or e2e specs):

```json
{
  "$schema": "./node_modules/oxlint/configuration_schema.json",
  "extends": ["./node_modules/@bottrall/oxlint-config/oxlint/app.json"],
  "plugins": [],
  "settings": {
    "better-tailwindcss": { "entryPoint": "./src/styles.css" }
  },
  "overrides": [
    {
      "files": ["src/**/*.{ts,tsx}"],
      "rules": {
        "import/no-default-export": "error",
        "bottrall/require-colocated-test": "error"
      }
    }
  ],
  "ignorePatterns": ["node_modules/**", "dist/**", "coverage/**"]
}
```

- `"plugins": []` and `ignorePatterns` are there for the same reasons as in a plain repo.
- `settings` is required for the Tailwind rules: without `entryPoint`, `better-tailwindcss` cannot see your theme and reports `No tailwind css entry point found`. Only `entryPoint` goes here; the class selectors (`class`, `className`, `cx()`, and variables named like `buttonClasses`) are already set in `app.json`'s rule options, so name your class-joining helper `cx`.
- The `overrides` entry is where the source-only rules live, because only you know where your source is. Add more globs to `files` (for example `"world/**/*.ts"`) or more entries for project-specific rules such as `no-restricted-imports` boundaries.
- The unit-test rules are already scoped to `**/*.test.{ts,tsx}`. Name Playwright specs `*.spec.ts` (Playwright's default) so they stay out of that block.
- `app.json` turns on oxlint's React Compiler rules, including `react/unsupported-syntax`, which oxlint leaves off by default. They report code that breaks the Rules of React or uses syntax the compiler will never support, both of which stop it optimising a component. The other compiler rules oxlint leaves off stay off, such as `react/todo`, which reports valid code the compiler can't handle yet.
- `app.json` turns on `react/no-unknown-property`, so write `className`, not `class`.
- `app.json` turns off the `vitest/padding-around-*` rules, which require blank lines around test blocks and `expect` groups. Blank lines are layout, which oxfmt owns, not lint.
- `app.json` turns away `vi.mock`, `vi.doMock` and `vi.spyOn` in unit tests with `no-restricted-properties`. If you set `no-restricted-properties` yourself for test files, your options replace these for those files, so repeat the three `vi` entries.

`.oxfmtrc.json` — oxfmt sorts Tailwind classes in `class`, `className` and `cx()` calls, which is why `app.json` only enforces class order on class-named variables:

```json
{
  "$schema": "./node_modules/oxfmt/configuration_schema.json",
  "ignorePatterns": ["node_modules/**", "dist/**", "coverage/**", "pnpm-lock.yaml"],
  "sortImports": { "sortSideEffects": true },
  "sortTailwindcss": {
    "stylesheet": "./src/styles.css",
    "functions": ["cx"],
    "preserveWhitespace": true
  }
}
```

`tsconfig.json` — keep `paths`, `include` and `types` in your own file:

```json
{
  "extends": "@bottrall/oxlint-config/tsconfig/app.json",
  "compilerOptions": {
    "types": ["node", "vite/client"],
    "paths": { "~/*": ["./src/*"] }
  },
  "include": ["src", "e2e", "vite.config.ts"]
}
```

## What `extends` carries

Checked against oxlint 1.97.0 with this package installed into a consumer's `node_modules`:

| Key in a shared config                                      | Reaches the consumer?                                                                                                                                          |
| ----------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `rules`, `categories`, `options`                            | Yes.                                                                                                                                                           |
| `plugins`                                                   | Yes, merged with the consumer's. If the consumer leaves `plugins` out, oxlint also adds its defaults (`unicorn`, `typescript`, `oxc`), so set `"plugins": []`. |
| `jsPlugins`                                                 | Yes. Paths and package names resolve relative to the shared config file, so the consumer never repeats them.                                                   |
| `overrides` (with their `plugins`, `jsPlugins` and `rules`) | Yes, and their `files` globs match paths relative to the consumer's project. A consumer's own overrides can use `bottrall/*` rules without listing the plugin. |
| `extends` inside a shared config                            | Yes (`app.json` extends `base.json`).                                                                                                                          |
| `settings`                                                  | No — the consumer must set them.                                                                                                                               |
| `ignorePatterns`                                            | No — the consumer must set them.                                                                                                                               |

`extends` takes file paths only, not package specifiers, hence `./node_modules/@bottrall/oxlint-config/...`.

## Rules

| Rule                                | In                        | Reports                                                                                                                                                                                                                           |
| ----------------------------------- | ------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `bottrall/ambient-state`            | base                      | `Date.now()`, `new Date()` with no arguments, `Math.random()` and `process.env`, outside a parameter's default value (`now = Date.now()`), a `*.config.*` file or an entry point. Option: `{ "entryPoints": ["<path suffix>"] }`. |
| `bottrall/no-inheritance`           | base                      | `extends` on a class, except for subclasses of an `…Error`.                                                                                                                                                                       |
| `bottrall/no-explicit-return-types` | base                      | Function return type annotations, except type predicates and assertion signatures.                                                                                                                                                |
| `bottrall/no-type-casts`            | base                      | `as T` and `<T>x` casts, except `as const`.                                                                                                                                                                                       |
| `bottrall/no-screaming-case`        | base                      | `SCREAMING_CASE` variable names (not in `.d.ts` files).                                                                                                                                                                           |
| `bottrall/test-order`               | base                      | In a `*.test.ts(x)`, a `describe(fn, …)` after the `describe` of a function its colocated `*.ts(x)` exports later. Default exports are not checked.                                                                               |
| `bottrall/no-comments`              | base                      | Every comment but a machine instruction, a license notice or a third-party issue linked by URL.                                                                                                                                   |
| `bottrall/no-unlintable-classes`    | app                       | `class` / `className` values and `cx()` arguments that the Tailwind rules cannot see.                                                                                                                                             |
| `bottrall/require-colocated-test`   | app, your source override | A module that exports a function, component or class with no sibling `*.test.*` / `*.spec.*` file.                                                                                                                                |
| `no-restricted-properties`          | app, unit tests           | `vi.mock`, `vi.doMock` and `vi.spyOn`.                                                                                                                                                                                            |
| `vitest/no-restricted-matchers`     | app, unit tests           | Snapshot matchers: `toMatchSnapshot`, `toMatchInlineSnapshot`, `toMatchFileSnapshot`, `toThrowErrorMatchingSnapshot` and `toThrowErrorMatchingInlineSnapshot`, also after `resolves.` or `rejects.`.                              |
| `import/no-default-export`          | your source override      | `export default` and `export { x as default }`.                                                                                                                                                                                   |

`bottrall/ambient-state` lets an entry point read process-wide state, since that's where it's read and passed in. List yours in `.oxlintrc.json`'s `rules`:

```json
"rules": {
  "bottrall/ambient-state": ["error", { "entryPoints": ["src/main.tsx"] }]
}
```

`bottrall/no-comments` leaves alone the shebang, `/// <reference>`, a release-please marker standing alone in its comment (`// x-release-please-version`, `// x-release-please-start-version` … `// x-release-please-end`, and the `major`, `minor` and `patch` forms), a license notice (a comment starting with `SPDX-License-Identifier:` or `Copyright`), and a comment that links an `http(s)` URL. Everything else is reported, a JSDoc block, an `oxlint-` or `eslint-` directive, a `@ts-` directive and a `v8`, `c8` or `istanbul` `ignore` coverage directive included; a directive that switches a check off is reported even with a URL. Delete the comment and make the code obvious: rename what's unclear, or redesign what needs explaining. Pin a why in a test only as a last resort. A linked comment is left alone with every line it wraps over (an unbroken run of whole-line `//` comments, or a block comment): it's there for one thing, a workaround for an actual issue in third-party code we don't control. Say why the workaround is needed and link that issue, or the page that documents the behaviour. The rule can only see that a URL is there, not that it earns its place, so never add one just to keep a comment.

The rules without a `bottrall/` prefix are oxlint's own. To use a `bottrall/*` rule outside these configs, load the plugin yourself with `"jsPlugins": ["./node_modules/@bottrall/oxlint-config/plugin/index.js"]`.

## Contributing

Everything runs through `bin/`, from this directory:

| Command                    | What it does                                                                                            |
| -------------------------- | ------------------------------------------------------------------------------------------------------- |
| `bin/setup`                | Install dependencies.                                                                                   |
| `bin/test [paths]`         | Run the tests with `node --test`; they drive the real oxlint CLI over the fixtures in `test/fixtures/`. |
| `bin/lint [--fix] [paths]` | oxlint with this package's own `base.json`, and `oxfmt --check` (`--fix` fixes both).                   |
| `bin/build`                | `pnpm pack` into a temp dir and check the tarball's contents.                                           |
| `bin/check`                | `bin/lint --fix`, then `bin/test`.                                                                      |
| `bin/ci`                   | What CI runs: `bin/lint`, `bin/test`, `bin/build`.                                                      |

A rule's tests are a fixture directory, `test/fixtures/rules/<rule>/`: files named `invalid*` mark each line the rule must report with `✗`, and every other file must not be reported at all.

## License

[MIT](LICENSE)
