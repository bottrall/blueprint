# Changelog

## [0.5.0](https://github.com/bottrall/workshop/compare/oxlint-config-v0.4.0...oxlint-config-v0.5.0) (2026-12-23)


### ⚠ BREAKING CHANGES

* `oxlint/app.json` and `tsconfig/app.json` now expect a React app. A Preact app must set `jsxImportSource` to `preact` itself, turn `react/immutability` off if it writes to signals, and turn `react/no-unknown-property` off if it uses `class`.

### Features

* allow a comment that links a third-party issue ([#172](https://github.com/bottrall/workshop/issues/172)) ([648f642](https://github.com/bottrall/workshop/commit/648f642ebc13e7b7b586c41f11e6c46b522abc88))
* enable unopinionated unicorn and more restriction rules ([#178](https://github.com/bottrall/workshop/issues/178)) ([589e935](https://github.com/bottrall/workshop/commit/589e93518ce11bdfa34dfa49ac457a922521f1bd))
* move the app stack to React with React Compiler ([#167](https://github.com/bottrall/workshop/issues/167)) ([c382c35](https://github.com/bottrall/workshop/commit/c382c35f5066086c495a2cae4469e7bb2ca01dd4))

## [0.4.0](https://github.com/bottrall/workshop/compare/oxlint-config-v0.3.1...oxlint-config-v0.4.0) (2026-12-21)


### ⚠ BREAKING CHANGES

* Bottrall/NoArgumentMutation and bottrall/no-argument-mutation are gone: delete any mention of them from .rubocop.yml and .oxlintrc.json.

### Features

* remove Bottrall/NoArgumentMutation and bottrall/no-argument-mutation ([#158](https://github.com/bottrall/workshop/issues/158)) ([8fc0021](https://github.com/bottrall/workshop/commit/8fc0021c53cb1e504e90f8c7b83b234cc73f5296)), closes [#152](https://github.com/bottrall/workshop/issues/152)

## [0.3.1](https://github.com/bottrall/blueprint/compare/oxlint-config-v0.3.0...oxlint-config-v0.3.1) (2026-12-19)


### Bug Fixes

* leave release-please markers alone in Bottrall/NoComments and bottrall/no-comments ([#141](https://github.com/bottrall/blueprint/issues/141)) ([4708a71](https://github.com/bottrall/blueprint/commit/4708a71e9de0230f5d0dfb828f77c5bfbf50525a))

## [0.3.0](https://github.com/bottrall/blueprint/compare/oxlint-config-v0.2.2...oxlint-config-v0.3.0) (2026-12-19)


### ⚠ BREAKING CHANGES

* bottrall/require-disable-description is gone: delete it from any .oxlintrc.json that names it. bottrall/no-comments now reports every oxlint-disable, eslint-disable, @ts-expect-error, @ts-ignore, @ts-nocheck and v8, c8 or istanbul ignore comment, and typescript/ban-ts-comment reports a described @ts-expect-error too. Delete each one and fix the code it hid, testing any branch coverage skipped and deleting a branch no test can reach. bottrall/require-colocated-test no longer takes options: delete its { "exempt": [...] } and give each file it named a colocated test. Delete any override that turns bottrall/no-comments off for generated code.

### Features

* remove bottrall/require-disable-description and let no comment switch a rule off ([#135](https://github.com/bottrall/blueprint/issues/135)) ([b1de620](https://github.com/bottrall/blueprint/commit/b1de620601bf9f8c93c579a342485ee50cc71569))

## [0.2.2](https://github.com/bottrall/blueprint/compare/oxlint-config-v0.2.1...oxlint-config-v0.2.2) (2026-12-19)


### Bug Fixes

* **deps:** update all non-major dependencies ([#129](https://github.com/bottrall/blueprint/issues/129)) ([1085d23](https://github.com/bottrall/blueprint/commit/1085d23d7285699bdb52f54ad6684826e22f1019))

## [0.2.1](https://github.com/bottrall/blueprint/compare/oxlint-config-v0.2.0...oxlint-config-v0.2.1) (2026-12-13)


### Bug Fixes

* oxlint-config 0.2.0 upgrade notes and TS mutation message ([#122](https://github.com/bottrall/blueprint/issues/122)) ([b6840e5](https://github.com/bottrall/blueprint/commit/b6840e56e00b5446b985fc72f95b349319ffcc6d))
* turn off vitest's padding-around rules in app.json ([#123](https://github.com/bottrall/blueprint/issues/123)) ([bcf3b48](https://github.com/bottrall/blueprint/commit/bcf3b4885123c202d125a1eb00bf3b9f2433a261)), closes [#117](https://github.com/bottrall/blueprint/issues/117)

## [0.2.0](https://github.com/bottrall/blueprint/compare/oxlint-config-v0.1.0...oxlint-config-v0.2.0) (2026-12-12)


### Features

* add ambient-state cops for process-wide state ([#64](https://github.com/bottrall/blueprint/issues/64)) ([450cb11](https://github.com/bottrall/blueprint/commit/450cb1160c1ba5e8db02d703ede900a614c9f4dc))
* add comment cops and oxlint twins for test, history, header ([#70](https://github.com/bottrall/blueprint/issues/70)) ([bc8f410](https://github.com/bottrall/blueprint/commit/bc8f410b09df6639ca925fc86a0159cfe36859c6))
* add no-argument-mutation rules for Ruby and TypeScript ([#57](https://github.com/bottrall/blueprint/issues/57)) ([ebbfdf0](https://github.com/bottrall/blueprint/commit/ebbfdf037571e39d781ee0eb384bd4cba2a051de))
* add TestOrder cop and test-order oxlint rule ([#75](https://github.com/bottrall/blueprint/issues/75)) ([f5c9917](https://github.com/bottrall/blueprint/commit/f5c991790795b05b85bfaa499c5e24f5e94140a4))
* flag a prose comment above a method of any length ([#88](https://github.com/bottrall/blueprint/issues/88)) ([cc5b378](https://github.com/bottrall/blueprint/commit/cc5b3788c35d28ff2b904005e356c5d46839e1ac))
* replace the comment cops with Bottrall/NoComments ([#93](https://github.com/bottrall/blueprint/issues/93)) ([bc48a79](https://github.com/bottrall/blueprint/commit/bc48a79b5e764f6cb74e9258fa2b98291a2eedc5))
* use oxlint built-ins for default exports, mocking, snapshots ([#61](https://github.com/bottrall/blueprint/issues/61)) ([bdc6c64](https://github.com/bottrall/blueprint/commit/bdc6c64eaa745ca8215b4f4620bc5868afa8926f))


### Bug Fixes

* **deps:** update all non-major dependencies ([#111](https://github.com/bottrall/blueprint/issues/111)) ([e0f8ab0](https://github.com/bottrall/blueprint/commit/e0f8ab065207d7c467b57a171165af4b78609f04))

## 0.1.0 (2026-11-14)


### Features

* add @bottrall/oxlint-config with the shared rules and configs ([#3](https://github.com/bottrall/blueprint/issues/3)) ([e3031c2](https://github.com/bottrall/blueprint/commit/e3031c2d47d8c97e95f997fc95f87fae82a3d3ba))


### Bug Fixes

* allow writing Preact signals from components ([#12](https://github.com/bottrall/blueprint/issues/12)) ([c42445f](https://github.com/bottrall/blueprint/commit/c42445f457c7d815aed1e8a364ba5c382ee0b5bd))
