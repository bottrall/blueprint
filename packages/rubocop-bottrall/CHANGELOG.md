# Changelog

## [0.6.0](https://github.com/bottrall/workshop/compare/rubocop-bottrall/v0.5.0...rubocop-bottrall/v0.6.0) (2026-12-23)


### Features

* allow a comment that links a third-party issue ([#172](https://github.com/bottrall/workshop/issues/172)) ([648f642](https://github.com/bottrall/workshop/commit/648f642ebc13e7b7b586c41f11e6c46b522abc88))

## [0.5.0](https://github.com/bottrall/workshop/compare/rubocop-bottrall/v0.4.1...rubocop-bottrall/v0.5.0) (2026-12-21)


### ⚠ BREAKING CHANGES

* Bottrall/NoArgumentMutation and bottrall/no-argument-mutation are gone: delete any mention of them from .rubocop.yml and .oxlintrc.json.

### Features

* remove Bottrall/NoArgumentMutation and bottrall/no-argument-mutation ([#158](https://github.com/bottrall/workshop/issues/158)) ([8fc0021](https://github.com/bottrall/workshop/commit/8fc0021c53cb1e504e90f8c7b83b234cc73f5296)), closes [#152](https://github.com/bottrall/workshop/issues/152)

## [0.4.1](https://github.com/bottrall/blueprint/compare/rubocop-bottrall/v0.4.0...rubocop-bottrall/v0.4.1) (2026-12-19)


### Bug Fixes

* allow the whole-method [@rbs](https://github.com/rbs) form on an overloaded method in Bottrall/RbsInlineForm ([#142](https://github.com/bottrall/blueprint/issues/142)) ([3f741af](https://github.com/bottrall/blueprint/commit/3f741af01493530d10e70f1566241925c3b4f37e))
* give a gem a version.rb that passes every rule without exclusions ([#143](https://github.com/bottrall/blueprint/issues/143)) ([cd434b8](https://github.com/bottrall/blueprint/commit/cd434b843e0408552ef745acce25ae81a8dbf649))
* leave release-please markers alone in Bottrall/NoComments and bottrall/no-comments ([#141](https://github.com/bottrall/blueprint/issues/141)) ([4708a71](https://github.com/bottrall/blueprint/commit/4708a71e9de0230f5d0dfb828f77c5bfbf50525a))
* let Bottrall/AmbientState leave classes under ObjectSpace alone ([#138](https://github.com/bottrall/blueprint/issues/138)) ([0498e19](https://github.com/bottrall/blueprint/commit/0498e1929731bfeec86e3c29cf974d3ca1d21525))
* stop Bottrall/NoArgumentMutation reading every update as Hash#update ([#139](https://github.com/bottrall/blueprint/issues/139)) ([f78b7f5](https://github.com/bottrall/blueprint/commit/f78b7f55aedb277a688b8768fd6be4ad809d118e))

## [0.4.0](https://github.com/bottrall/blueprint/compare/rubocop-bottrall/v0.3.2...rubocop-bottrall/v0.4.0) (2026-12-19)


### ⚠ BREAKING CHANGES

* Bottrall/RequireDisableReason is gone: delete it from .rubocop.yml. Bottrall/NoComments and Style/DisableCopsWithinSourceCodeDirective now report every rubocop:disable, rubocop:todo and rubocop:enable directive, and NoComments also reports steep: and simplecov: directives and :nocov:. Delete each one and fix the code it hid: restructure until the cop or Steep passes, test a branch coverage skipped, and delete a branch no test can reach. The gem's entry file is now rubocop/bottrall: a `plugins: [rubocop-bottrall]` entry and `gem 'rubocop-bottrall', require: false` keep working, but replace an explicit `require 'rubocop-bottrall'` with `require 'rubocop/bottrall'`.

### Features

* remove Bottrall/RequireDisableReason and let no comment switch a cop off ([#134](https://github.com/bottrall/blueprint/issues/134)) ([93f0483](https://github.com/bottrall/blueprint/commit/93f0483e7c337977ecd76b4004dbbb9d9d4c66e0))

## [0.3.2](https://github.com/bottrall/blueprint/compare/rubocop-bottrall/v0.3.1...rubocop-bottrall/v0.3.2) (2026-12-14)


### Bug Fixes

* **deps:** update all non-major dependencies ([#129](https://github.com/bottrall/blueprint/issues/129)) ([1085d23](https://github.com/bottrall/blueprint/commit/1085d23d7285699bdb52f54ad6684826e22f1019))

## [0.3.1](https://github.com/bottrall/blueprint/compare/rubocop-bottrall/v0.3.0...rubocop-bottrall/v0.3.1) (2026-12-13)


### Bug Fixes

* a Data record is never a namespace in Bottrall/DataDefine ([#125](https://github.com/bottrall/blueprint/issues/125)) ([c788c23](https://github.com/bottrall/blueprint/commit/c788c23ed361584e478cd8a50751dd6488e51db9)), closes [#112](https://github.com/bottrall/blueprint/issues/112)
* leave splatted conditionals alone in Bottrall/EnumeratorShapes ([#118](https://github.com/bottrall/blueprint/issues/118)) ([2229ba0](https://github.com/bottrall/blueprint/commit/2229ba07272b4a74facaea30d80c06223130c778)), closes [#113](https://github.com/bottrall/blueprint/issues/113)

## [0.3.0](https://github.com/bottrall/blueprint/compare/rubocop-bottrall/v0.2.0...rubocop-bottrall/v0.3.0) (2026-12-12)


### Features

* add ambient-state cops for process-wide state ([#64](https://github.com/bottrall/blueprint/issues/64)) ([450cb11](https://github.com/bottrall/blueprint/commit/450cb1160c1ba5e8db02d703ede900a614c9f4dc))
* add Bottrall/DataDefine cop for typed-field records only ([#62](https://github.com/bottrall/blueprint/issues/62)) ([854fcb0](https://github.com/bottrall/blueprint/commit/854fcb0fd26349a895fa813fecade034b7946cf4))
* add Bottrall/EnumeratorShapes cop ([#66](https://github.com/bottrall/blueprint/issues/66)) ([fa75f96](https://github.com/bottrall/blueprint/commit/fa75f9677d6af441666acd3b10f2d428269e2203))
* add Bottrall/NoMethodShadowing cop ([#65](https://github.com/bottrall/blueprint/issues/65)) ([ace7e3c](https://github.com/bottrall/blueprint/commit/ace7e3cd52cc6d57be465c1216b13700c2992b46))
* add Bottrall/RbsInlineForm cop for annotation form ([#63](https://github.com/bottrall/blueprint/issues/63)) ([95f0a3c](https://github.com/bottrall/blueprint/commit/95f0a3c87a1b85afa33b32bf505d3941021ac524))
* add comment cops and oxlint twins for test, history, header ([#70](https://github.com/bottrall/blueprint/issues/70)) ([bc8f410](https://github.com/bottrall/blueprint/commit/bc8f410b09df6639ca925fc86a0159cfe36859c6))
* add DescribeSigil cop for describe '.x' and '#x' ([#78](https://github.com/bottrall/blueprint/issues/78)) ([22b6413](https://github.com/bottrall/blueprint/commit/22b6413ad00e37d3d496bc2e654e0eb22e337545))
* add no-argument-mutation rules for Ruby and TypeScript ([#57](https://github.com/bottrall/blueprint/issues/57)) ([ebbfdf0](https://github.com/bottrall/blueprint/commit/ebbfdf037571e39d781ee0eb384bd4cba2a051de))
* add RequireTestFile cop for modules of behaviour ([#76](https://github.com/bottrall/blueprint/issues/76)) ([010e899](https://github.com/bottrall/blueprint/commit/010e899ab4dc0f80c7b85d28bc2c5a74c3f8b4cc))
* add run-time test-order check to the Ruby starter ([#79](https://github.com/bottrall/blueprint/issues/79)) ([8333921](https://github.com/bottrall/blueprint/commit/8333921d6093f042a39f12140126fc0a8ca28250))
* add TestOrder cop and test-order oxlint rule ([#75](https://github.com/bottrall/blueprint/issues/75)) ([f5c9917](https://github.com/bottrall/blueprint/commit/f5c991790795b05b85bfaa499c5e24f5e94140a4))
* check the lint surface and Steepfile duplicates in starters ([#71](https://github.com/bottrall/blueprint/issues/71)) ([71c596b](https://github.com/bottrall/blueprint/commit/71c596b1fd8f171f8f41d1cc6b5a7304477ca2f6)), closes [#49](https://github.com/bottrall/blueprint/issues/49)
* drop Bottrall/NoMethodShadowing cop ([#87](https://github.com/bottrall/blueprint/issues/87)) ([f853595](https://github.com/bottrall/blueprint/commit/f85359538a2eba9bec9cc22be968925086df8f50)), closes [#84](https://github.com/bottrall/blueprint/issues/84)
* flag a prose comment above a method of any length ([#88](https://github.com/bottrall/blueprint/issues/88)) ([cc5b378](https://github.com/bottrall/blueprint/commit/cc5b3788c35d28ff2b904005e356c5d46839e1ac))
* gate branch coverage at 100% in the starters ([#67](https://github.com/bottrall/blueprint/issues/67)) ([ad6165b](https://github.com/bottrall/blueprint/commit/ad6165b73edc51e4b42a7aef21fd3a707f60f615))
* replace the comment cops with Bottrall/NoComments ([#93](https://github.com/bottrall/blueprint/issues/93)) ([bc48a79](https://github.com/bottrall/blueprint/commit/bc48a79b5e764f6cb74e9258fa2b98291a2eedc5))
* share one test-path mapping between the cops and the Ruby starter ([#107](https://github.com/bottrall/blueprint/issues/107)) ([1d8a192](https://github.com/bottrall/blueprint/commit/1d8a192c059b86ae4effb80d8a8caff542df6ce1)), closes [#94](https://github.com/bottrall/blueprint/issues/94)
* tighten base.yml cop settings ([#56](https://github.com/bottrall/blueprint/issues/56)) ([4b61a64](https://github.com/bottrall/blueprint/commit/4b61a64650e1b67dc3c97bf754f8ff2b1bd31300))
* type-check ruby/ with rbs-inline and Steep ([#81](https://github.com/bottrall/blueprint/issues/81)) ([8e42f7d](https://github.com/bottrall/blueprint/commit/8e42f7df8de7d30da4a02aa88260b411b972f5f0))


### Bug Fixes

* lint the Ruby starter in CI and fix HeaderComment crash ([#80](https://github.com/bottrall/blueprint/issues/80)) ([63f7373](https://github.com/bottrall/blueprint/commit/63f7373f8840fc6206b657301f542c2ecafab541))

## [0.2.0](https://github.com/bottrall/blueprint/compare/rubocop-bottrall/v0.1.0...rubocop-bottrall/v0.2.0) (2026-11-15)


### Features

* add Bottrall/MultipleAssertions, which also checks spec-style tests ([#23](https://github.com/bottrall/blueprint/issues/23)) ([1b3e2b1](https://github.com/bottrall/blueprint/commit/1b3e2b14872a4a7f367dc920a53403e392552487))

## 0.1.0 (2026-11-14)


### Features

* add rubocop-bottrall with the shared Ruby style and cops ([#1](https://github.com/bottrall/blueprint/issues/1)) ([b693705](https://github.com/bottrall/blueprint/commit/b6937056c768e6d69e55e0ac60ca846f7ce3dcf1))
