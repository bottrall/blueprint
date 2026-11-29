# shellcheck shell=bash
# bin/lint

test_lint_ruby_runs_rake_lint() {
  repo ruby
  run bin/lint
  assert_calls 'bundle exec rake lint'
}

test_lint_ruby_fix_passes_autocorrect() {
  repo ruby
  run bin/lint --fix
  assert_calls 'bundle exec rake lint RUBOCOP_OPTS=-a'
}

test_lint_ruby_passes_flags_and_paths_to_rubocop() {
  repo ruby
  run bin/lint --fix --format simple lib/a.rb
  assert_calls 'bundle exec rake lint RUBOCOP_OPTS=-a\ --format\ simple\ lib/a.rb'
}

test_lint_ruby_checks_the_surface_after_rubocop_fails() {
  repo ruby
  file exe/tool
  ruby_files exe/tool
  fails 'bundle exec rake lint*'
  run bin/lint
  assert_output "bin/lint: RuboCop skips the Ruby files above"
}

test_lint_ruby_with_paths_skips_the_surface_checks() {
  repo ruby
  file exe/tool
  ruby_files exe/tool
  run bin/lint lib/a.rb
  assert_status 0
}

test_lint_ruby_fails_when_git_cannot_list_the_files() {
  repo ruby
  rm -rf .git
  run bin/lint
  assert_status 128
}

test_lint_ruby_passes_a_skipped_ruby_file_git_ignores() {
  repo ruby
  file .gitignore "tmp/"
  file tmp/a.rb
  ruby_files tmp/a.rb
  run bin/lint
  assert_status 0
}

test_lint_ruby_fails_when_rubocop_cannot_list_the_ruby_files() {
  repo ruby
  fails 'bundle exec rubocop --list-target-files --force-default-config*'
  run bin/lint
  assert_status 1
}

test_lint_ruby_fails_when_rubocop_cannot_list_the_files_it_lints() {
  repo ruby
  fails 'bundle exec rubocop --list-target-files --ignore-parent-exclusion'
  run bin/lint
  assert_status 1
}

test_lint_ruby_fails_when_rubocop_skips_a_ruby_file() {
  repo ruby
  file exe/tool
  ruby_files exe/tool
  run bin/lint
  assert_status 1
}

test_lint_ruby_names_the_ruby_files_rubocop_skips() {
  repo ruby
  file bin/console
  file exe/tool
  file lib/a.rb
  ruby_files bin/console exe/tool lib/a.rb
  rubocop_files lib/a.rb
  run bin/lint
  assert_output "bin/console
exe/tool
bin/lint: RuboCop skips the Ruby files above: delete the Exclude in .rubocop.yml that drops them"
}

test_lint_ruby_passes_a_ruby_file_rubocop_lints() {
  repo ruby
  file exe/tool
  ruby_files exe/tool
  rubocop_files exe/tool
  run bin/lint
  assert_status 0
}

test_lint_ruby_passes_without_a_rubocop_yml() {
  repo ruby
  run bin/lint
  assert_status 0
}

test_lint_ruby_passes_a_commented_out_include_on_a_bottrall_cop() {
  repo ruby
  file .rubocop.yml $'Bottrall/NoMocking:\n  # Include:\n  Enabled: true\n'
  run bin/lint
  assert_status 0
}

test_lint_ruby_fails_when_a_bottrall_cop_sets_include() {
  repo ruby
  file .rubocop.yml $'Bottrall/NoMocking:\n  Include:\n    - test/a_test.rb\n'
  run bin/lint
  assert_status 1
}

test_lint_ruby_names_the_bottrall_cop_that_sets_include() {
  repo ruby
  file .rubocop.yml $'AllCops:\n  NewCops: enable\nBottrall/NoMocking:\n  OwnedNamespaces:\n    - Shop\n  Include:\n    - test/a_test.rb\n'
  run bin/lint
  assert_output ".rubocop.yml:6: Bottrall/NoMocking sets Include:, which replaces the files the cop picks itself: delete it, and list any file the cop must skip under its Exclude:"
}

test_lint_ruby_fails_when_a_bottrall_cop_sets_include_inline() {
  repo ruby
  file .rubocop.yml $'Bottrall/NoMocking: { Include: [test/a_test.rb] }\n'
  run bin/lint
  assert_status 1
}

test_lint_ruby_passes_include_on_a_cop_after_a_bottrall_one() {
  repo ruby
  file .rubocop.yml $'Bottrall/NoMocking:\n  Enabled: true\nStyle/StaticClass:\n  Include:\n    - lib/**/*\n'
  run bin/lint
  assert_status 0
}

test_lint_ruby_passes_exclude_on_a_bottrall_cop() {
  repo ruby
  file .rubocop.yml $'Bottrall/NoMocking:\n  Exclude:\n    - test/a_test.rb\n'
  run bin/lint
  assert_status 0
}

test_lint_ruby_checks_the_includes_after_the_surface_fails() {
  repo ruby
  file exe/tool
  ruby_files exe/tool
  file .rubocop.yml $'Bottrall/NoMocking:\n  Include:\n    - test/a_test.rb\n'
  run bin/lint
  assert_output ".rubocop.yml:2: Bottrall/NoMocking sets Include:"
}

test_lint_ts_runs_oxlint_then_oxfmt() {
  repo ts
  run bin/lint
  assert_calls 'pnpm exec oxlint' 'pnpm exec oxfmt --check'
}

test_lint_ts_fix_fixes_and_formats() {
  repo ts
  run bin/lint --fix
  assert_calls 'pnpm exec oxlint --fix' 'pnpm exec oxfmt --write'
}

test_lint_ts_passes_flags_to_oxlint_and_paths_to_both() {
  repo ts
  run bin/lint --quiet web/a.ts
  assert_calls 'pnpm exec oxlint --quiet web/a.ts' 'pnpm exec oxfmt --check web/a.ts'
}

test_lint_ts_runs_oxfmt_after_oxlint_fails() {
  repo ts
  fails 'pnpm exec oxlint*'
  run bin/lint
  assert_calls 'pnpm exec oxlint' 'pnpm exec oxfmt --check'
}

test_lint_ts_fails_when_oxlint_fails() {
  repo ts
  fails 'pnpm exec oxlint*'
  run bin/lint
  assert_status 1
}

test_lint_ts_fails_when_oxfmt_fails() {
  repo ts
  fails 'pnpm exec oxfmt*'
  run bin/lint
  assert_status 1
}

test_lint_ts_checks_the_surface_after_oxfmt_fails() {
  repo ts
  file web/a.ts
  fails 'pnpm exec oxfmt*'
  run bin/lint
  assert_output "bin/lint: oxlint skips the files above"
}

test_lint_ts_with_paths_skips_the_surface_check() {
  repo ts
  file web/a.ts
  run bin/lint web/b.ts
  assert_status 0
}

test_lint_ts_fails_when_git_cannot_list_the_files() {
  repo ts
  rm -rf .git
  run bin/lint
  assert_status 128
}

test_lint_ts_passes_a_tracked_file_deleted_from_the_checkout() {
  repo ts
  git_repo
  file web/a.ts
  commit
  rm web/a.ts
  run bin/lint
  assert_status 0
}

test_lint_ts_fails_when_oxlint_cannot_list_the_files_it_lints() {
  repo ts
  fails 'pnpm exec oxlint --debug=files'
  run bin/lint
  assert_status 1
}

test_lint_ts_passes_a_file_that_is_not_js_or_ts() {
  repo ts
  file web/a.json '{}'
  run bin/lint
  assert_status 0
}

test_lint_ts_passes_a_minified_file_oxlint_leaves_out() {
  repo ts
  file web/a.min.js
  run bin/lint
  assert_status 0
}

test_lint_ts_fails_when_oxlint_skips_a_js_file() {
  repo ts
  file web/a.jsx
  run bin/lint
  assert_status 1
}

test_lint_ts_fails_when_oxlint_skips_a_module_ts_file() {
  repo ts
  file web/a.cts
  run bin/lint
  assert_status 1
}

test_lint_ts_names_the_files_oxlint_skips() {
  repo ts
  file web/a.ts
  file web/b.mjs
  file web/c.tsx
  oxlint_files web/a.ts
  run bin/lint
  assert_output "web/b.mjs
web/c.tsx
bin/lint: oxlint skips the files above: delete the ignore pattern (.oxlintrc.json's ignorePatterns, or .gitignore) that drops them"
}

test_lint_ts_passes_a_file_oxlint_lints() {
  repo ts
  file web/a.ts
  oxlint_files web/a.ts
  run bin/lint
  assert_status 0
}

test_lint_mixed_runs_ruby_then_ts() {
  repo mixed
  run bin/lint
  assert_calls 'bundle exec rake lint' 'pnpm exec oxlint' 'pnpm exec oxfmt --check'
}

test_lint_mixed_fix_fixes_both() {
  repo mixed
  run bin/lint --fix
  assert_calls 'bundle exec rake lint RUBOCOP_OPTS=-a' 'pnpm exec oxlint --fix' 'pnpm exec oxfmt --write'
}

test_lint_mixed_runs_ts_after_ruby_fails() {
  repo mixed
  fails 'bundle exec rake lint*'
  run bin/lint
  assert_calls 'bundle exec rake lint' 'pnpm exec oxlint' 'pnpm exec oxfmt --check'
}

test_lint_mixed_fails_when_ruby_fails() {
  repo mixed
  fails 'bundle exec rake lint*'
  run bin/lint
  assert_status 1
}

test_lint_mixed_routes_each_path_to_its_linter() {
  repo mixed
  run bin/lint lib/a.rb web/b.tsx Gemfile
  assert_calls 'bundle exec rake lint RUBOCOP_OPTS=lib/a.rb\ Gemfile' 'pnpm exec oxlint web/b.tsx' 'pnpm exec oxfmt --check web/b.tsx'
}

test_lint_mixed_starts_only_ts_for_ts_paths() {
  repo mixed
  run bin/lint --fix web/b.ts
  assert_calls 'pnpm exec oxlint --fix web/b.ts' 'pnpm exec oxfmt --write web/b.ts'
}

test_lint_mixed_rejects_a_path_of_neither_stack() {
  repo mixed
  run bin/lint docs/
  assert_status 2
}

test_lint_mixed_rejects_runner_flags_for_both_stacks() {
  repo mixed
  run bin/lint --quiet
  assert_output "--quiet can only go to one stack's runner; pass --only=ruby or --only=ts"
}

test_lint_mixed_allows_fix_for_both_stacks() {
  repo mixed
  run bin/lint --fix
  assert_status 0
}

test_lint_mixed_only_ts_takes_runner_flags() {
  repo mixed
  run bin/lint --only=ts --quiet
  assert_calls 'pnpm exec oxlint --quiet' 'pnpm exec oxfmt --check'
}
