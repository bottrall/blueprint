# shellcheck shell=bash

test_suppressions_rejects_arguments() {
  repo none
  git_repo
  run bin/suppressions --report
  assert_status 2
}

test_suppressions_fails_when_git_cannot_list_the_files() {
  repo none
  rm -rf .git
  run bin/suppressions
  assert_status 128
}

test_suppressions_passes_without_a_suppression() {
  repo none
  git_repo
  file lib/a.rb "x = 1"
  run bin/suppressions
  assert_status 0
}

test_suppressions_fails_on_a_suppression_already_committed() {
  repo none
  file lib/a.rb "x # rubocop:disable Foo"
  git_repo
  run bin/suppressions
  assert_status 1
}

test_suppressions_lists_a_suppression_in_a_file_staged_but_not_committed() {
  repo none
  git_repo
  file lib/a.rb "x # rubocop:disable Foo"
  git add lib/a.rb
  run bin/suppressions
  assert_output "lib/a.rb:1:x # rubocop:disable Foo"
}

test_suppressions_skips_a_gem_bundler_installed_into_an_untracked_directory() {
  repo none
  file .gitignore "/tmp/"
  git_repo
  file vendor/bundle/ruby/3.4.0/gems/foo-1.0/lib/foo.rb "x # rubocop:disable Foo"
  run bin/suppressions
  assert_status 0
}

test_suppressions_skips_the_config_of_a_gem_bundler_installed() {
  repo none
  git_repo
  file vendor/bundle/ruby/3.4.0/gems/foo-1.0/.rubocop.yml $'Style/Foo:\n  Exclude:\n    - lib/foo.rb\n'
  run bin/suppressions
  assert_status 0
}

test_suppressions_skips_a_tracked_file_deleted_from_the_checkout() {
  repo none
  file lib/a.rb "x # rubocop:disable Foo"
  file lib/.rubocop.yml $'Style/Foo:\n  Exclude:\n    - a.rb\n'
  git_repo
  rm lib/a.rb lib/.rubocop.yml
  run bin/suppressions
  assert_status 0
}

test_suppressions_skips_markdown() {
  repo none
  file docs/guide.md "Never add a rubocop:disable."
  git_repo
  run bin/suppressions
  assert_status 0
}

test_suppressions_skips_itself() {
  repo none
  git_repo
  run bin/suppressions
  assert_status 0
}

test_suppressions_lists_every_marker() {
  repo none
  file lib/a.rb $'# rubocop:disable Foo\n# rubocop:todo Foo\nx # steep:ignore\n# simplecov:disable branch\n# :nocov:\n'
  file lib/a.ts $'// oxlint-disable-next-line\n// eslint-disable-line\n// @ts-expect-error\n// @ts-ignore\n// @ts-nocheck\n'
  file lib/b.ts $'/* istanbul ignore next */\n/* c8 ignore next */\n/* v8 ignore next */\n// prettier-ignore\n// oxfmt-ignore\n'
  file bin/tool $'# shellcheck disable=SC2086\n'
  file test/coverage.rb $'add_filter "lib/a.rb"\nnocov_token "skip"\n'
  git_repo
  run bin/suppressions
  assert_output "bin/tool:1:# shellcheck disable=SC2086
lib/a.rb:1:# rubocop:disable Foo
lib/a.rb:2:# rubocop:todo Foo
lib/a.rb:3:x # steep:ignore
lib/a.rb:4:# simplecov:disable branch
lib/a.rb:5:# :nocov:
lib/a.ts:1:// oxlint-disable-next-line
lib/a.ts:2:// eslint-disable-line
lib/a.ts:3:// @ts-expect-error
lib/a.ts:4:// @ts-ignore
lib/a.ts:5:// @ts-nocheck
lib/b.ts:1:/* istanbul ignore next */
lib/b.ts:2:/* c8 ignore next */
lib/b.ts:3:/* v8 ignore next */
lib/b.ts:4:// prettier-ignore
lib/b.ts:5:// oxfmt-ignore
test/coverage.rb:1:add_filter \"lib/a.rb\"
test/coverage.rb:2:nocov_token \"skip\""
}

test_suppressions_lists_a_rubocop_directive_spaced_out() {
  repo none
  file lib/a.rb "x # rubocop : disable Foo"
  git_repo
  run bin/suppressions
  assert_output "lib/a.rb:1:x # rubocop : disable Foo"
}

test_suppressions_lists_include_on_a_cop() {
  repo none
  file .rubocop.yml $'AllCops:\n  NewCops: enable\nBottrall/NoMocking:\n  OwnedNamespaces:\n    - Shop\n  Include:\n    - test/a_test.rb\n'
  git_repo
  run bin/suppressions
  assert_output ".rubocop.yml:6:  Include:"
}

test_suppressions_lists_exclude_on_a_cop() {
  repo none
  file .rubocop.yml $'Style/StaticClass:\n  Exclude:\n    - lib/a.rb\n'
  git_repo
  run bin/suppressions
  assert_output ".rubocop.yml:2:  Exclude:"
}

test_suppressions_lists_exclude_on_a_department() {
  repo none
  file .rubocop.yml $'Metrics:\n  Exclude:\n    - lib/a.rb\n'
  git_repo
  run bin/suppressions
  assert_output ".rubocop.yml:2:  Exclude:"
}

test_suppressions_lists_an_inline_exclude_on_a_cop() {
  repo none
  file .rubocop.yml $'Bottrall/NoMocking: { Exclude: [test/a_test.rb] }\n'
  git_repo
  run bin/suppressions
  assert_output ".rubocop.yml:1:Bottrall/NoMocking: { Exclude: [test/a_test.rb] }"
}

test_suppressions_lists_exclude_in_any_rubocop_config() {
  repo none
  file lib/.rubocop_todo.yml $'Style/Foo:\n  Exclude:\n    - a.rb\n'
  git_repo
  run bin/suppressions
  assert_output "lib/.rubocop_todo.yml:2:  Exclude:"
}

test_suppressions_passes_exclude_on_allcops() {
  repo none
  file .rubocop.yml $'AllCops:\n  Exclude:\n    - db/schema.rb\n'
  git_repo
  run bin/suppressions
  assert_status 0
}

test_suppressions_passes_a_commented_out_exclude() {
  repo none
  file .rubocop.yml $'Style/Foo:\n  # Exclude:\n  Enabled: true\n'
  git_repo
  run bin/suppressions
  assert_status 0
}

test_suppressions_passes_the_inherit_mode_that_merges_exclude() {
  repo none
  file .rubocop.yml $'inherit_mode:\n  merge:\n    - Exclude\n'
  git_repo
  run bin/suppressions
  assert_status 0
}

test_suppressions_lists_an_ignore_in_the_steepfile() {
  repo none
  file Steepfile $'target :lib do\n  check \'lib\'\n  ignore \'lib/a.rb\'\nend\n'
  git_repo
  run bin/suppressions
  assert_output "Steepfile:3:  ignore 'lib/a.rb'"
}

test_suppressions_lists_steep_diagnostics_looser_than_all_error() {
  repo none
  file Steepfile $'target :lib do\n  configure_code_diagnostics(D::Ruby.default)\nend\n'
  git_repo
  run bin/suppressions
  assert_output "Steepfile:2:  configure_code_diagnostics(D::Ruby.default)"
}

test_suppressions_lists_steep_diagnostics_a_block_loosens() {
  repo none
  file Steepfile $'target :lib do\n  configure_code_diagnostics(D::Ruby.all_error) do |hash|\n    hash[D::Ruby::NoMethod] = nil\n  end\nend\n'
  git_repo
  run bin/suppressions
  assert_output "Steepfile:2:  configure_code_diagnostics(D::Ruby.all_error) do |hash|"
}

test_suppressions_passes_steep_diagnostics_all_error() {
  repo none
  file Steepfile $'target :lib do\n  check \'lib\'\n  configure_code_diagnostics(D::Ruby.all_error)\nend\n'
  git_repo
  run bin/suppressions
  assert_status 0
}

test_suppressions_passes_steep_diagnostics_all_error_without_parentheses() {
  repo none
  file Steepfile $'target :lib do\n  configure_code_diagnostics D::Ruby.all_error\nend\n'
  git_repo
  run bin/suppressions
  assert_status 0
}

test_suppressions_lists_an_override_that_turns_a_rule_off() {
  repo none
  file .oxlintrc.json '{
  "overrides": [
    {
      "files": ["src/generated/**"],
      "rules": { "bottrall/no-comments": "off" }
    }
  ]
}
'
  git_repo
  run bin/suppressions
  assert_output '.oxlintrc.json:5:      "rules": { "bottrall/no-comments": "off" }'
}

test_suppressions_lists_an_override_that_turns_a_rule_to_a_warning() {
  repo none
  file .oxlintrc.json '{
  "overrides": [
    {
      "files": ["src/a.ts"],
      "rules": {
        "no-console": ["warn"]
      }
    }
  ]
}
'
  git_repo
  run bin/suppressions
  assert_output '.oxlintrc.json:6:        "no-console": ["warn"]'
}

test_suppressions_passes_an_override_that_turns_rules_on() {
  repo none
  file .oxlintrc.json '{
  "overrides": [
    {
      "files": ["src/**/*.{ts,tsx}"],
      "rules": {
        "import/no-default-export": "error",
        "bottrall/require-colocated-test": ["error", { "exempt": ["src/main.tsx"] }]
      }
    }
  ],
  "ignorePatterns": ["node_modules/**"]
}
'
  git_repo
  run bin/suppressions
  assert_status 0
}

test_suppressions_lists_a_coverage_exclude_in_the_vitest_config() {
  repo none
  file vitest.config.ts 'export default defineConfig({
  test: {
    coverage: {
      provider: "v8",
      exclude: ["src/main.tsx"],
      thresholds: { branches: 100 },
    },
  },
});
'
  git_repo
  run bin/suppressions
  assert_output 'vitest.config.ts:5:      exclude: ["src/main.tsx"],'
}

test_suppressions_lists_a_coverage_exclude_on_the_coverage_line() {
  repo none
  file web/vite.config.mts 'export default { test: { coverage: { exclude: ["src/main.tsx"] } } };
'
  git_repo
  run bin/suppressions
  assert_output 'web/vite.config.mts:1:export default { test: { coverage: { exclude: ["src/main.tsx"] } } };'
}

test_suppressions_lists_a_quoted_coverage_exclude() {
  repo none
  file vitest.config.js "export default {
  test: {
    'coverage': {
      'exclude': ['src/main.tsx'],
    },
  },
};
"
  git_repo
  run bin/suppressions
  assert_output "vitest.config.js:4:      'exclude': ['src/main.tsx'],"
}

test_suppressions_passes_a_vitest_config_without_a_coverage_exclude() {
  repo none
  file vitest.config.ts 'export default defineConfig({
  test: {
    include: ["src/**/*.test.{ts,tsx}"],
    coverage: {
      provider: "v8",
      include: ["src/**/*.{ts,tsx}"],
      thresholds: { perFile: true, branches: 100 },
    },
  },
});
'
  git_repo
  run bin/suppressions
  assert_status 0
}

test_suppressions_passes_an_exclude_after_the_coverage_block() {
  repo none
  file vitest.config.ts 'export default defineConfig({
  test: {
    coverage: {
      provider: "v8",
    },
    exclude: ["e2e/**"],
  },
});
'
  git_repo
  run bin/suppressions
  assert_status 0
}

test_suppressions_lists_a_disable_in_the_shellcheckrc() {
  repo none
  file .shellcheckrc $'source-path=SCRIPTDIR\ndisable=SC2086\n'
  git_repo
  run bin/suppressions
  assert_output ".shellcheckrc:2:disable=SC2086"
}

test_suppressions_says_to_fix_the_code_or_the_rule() {
  repo none
  file lib/a.rb "x # rubocop:disable Foo"
  git_repo
  run bin/suppressions
  assert_output "bin/suppressions: each line above switches a check off for some code: fix the code so the check passes, or, if the rule is wrong, fix the rule in bottrall/blueprint"
}
