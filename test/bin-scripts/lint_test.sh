# shellcheck shell=bash

SHELLCHECK_DISABLE="shellcheck disable"
SHELLCHECK_SOURCE="shellcheck source"

test_lint_ruby_runs_rake_lint() {
  repo ruby
  run bin/lint
  assert_calls 'bundle exec rake lint RUBOCOP_OPTS=--ignore-disable-comments'
}

test_lint_ruby_fix_passes_autocorrect() {
  repo ruby
  run bin/lint --fix
  assert_calls 'bundle exec rake lint RUBOCOP_OPTS=--ignore-disable-comments\ -a'
}

test_lint_ruby_passes_flags_and_paths_to_rubocop() {
  repo ruby
  run bin/lint --fix --format simple lib/a.rb
  assert_calls 'bundle exec rake lint RUBOCOP_OPTS=--ignore-disable-comments\ -a\ --format\ simple\ lib/a.rb'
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
  assert_calls 'bundle exec rake lint RUBOCOP_OPTS=--ignore-disable-comments' 'pnpm exec oxlint' 'pnpm exec oxfmt --check'
}

test_lint_mixed_fix_fixes_both() {
  repo mixed
  run bin/lint --fix
  assert_calls 'bundle exec rake lint RUBOCOP_OPTS=--ignore-disable-comments\ -a' 'pnpm exec oxlint --fix' 'pnpm exec oxfmt --write'
}

test_lint_mixed_runs_ts_after_ruby_fails() {
  repo mixed
  fails 'bundle exec rake lint*'
  run bin/lint
  assert_calls 'bundle exec rake lint RUBOCOP_OPTS=--ignore-disable-comments' 'pnpm exec oxlint' 'pnpm exec oxfmt --check'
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
  assert_calls 'bundle exec rake lint RUBOCOP_OPTS=--ignore-disable-comments\ lib/a.rb\ Gemfile' 'pnpm exec oxlint web/b.tsx' 'pnpm exec oxfmt --check web/b.tsx'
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

test_lint_ruby_runs_rubocop_so_no_disable_comment_hides_an_offence() {
  repo ruby
  run bin/lint --only=ruby
  assert_calls 'bundle exec rake lint RUBOCOP_OPTS=--ignore-disable-comments'
}

test_lint_fails_on_an_oxlint_directive_that_disables_no_comments() {
  repo ts
  file web/a.ts "/* oxlint-disable bottrall/no-comments, no-console */
console.log(1);
"
  oxlint_files web/a.ts
  git_repo
  run bin/lint
  assert_status 1
}

test_lint_lists_each_directive_with_its_file_and_line() {
  repo ts
  file web/a.ts "const a = 1;
/* oxlint-disable bottrall/no-comments, no-console */
"
  oxlint_files web/a.ts
  git_repo
  run bin/lint
  assert_output "web/a.ts:2:/* oxlint-disable bottrall/no-comments, no-console */"
}

test_lint_says_how_to_fix_a_directive() {
  repo ts
  file web/a.ts "// oxlint-disable-next-line no-console"
  oxlint_files web/a.ts
  git_repo
  run bin/lint
  assert_output "bin/lint: each line above switches a check off inline, which isn't allowed: delete it and fix the code, or, if the rule is genuinely wrong for this code, exempt the code in the linter's config instead, with a comment beside it saying why"
}

test_lint_lists_an_eslint_directive_after_code() {
  repo ts
  file web/a.js "console.log(1); // eslint-disable-line no-console"
  oxlint_files web/a.js
  git_repo
  run bin/lint
  assert_output "web/a.js:1:console.log(1); // eslint-disable-line no-console"
}

test_lint_lists_a_directive_in_a_jsx_comment() {
  repo ts
  file web/a.tsx "const a = <div>{/* oxlint-disable-next-line no-console */}</div>;"
  oxlint_files web/a.tsx
  git_repo
  run bin/lint
  assert_output "web/a.tsx:1:"
}

test_lint_lists_a_directive_on_its_own_line_in_a_block_comment() {
  repo ts
  file web/a.mjs "/*
  eslint-disable no-console
*/"
  oxlint_files web/a.mjs
  git_repo
  run bin/lint
  assert_output "web/a.mjs:2:  eslint-disable no-console"
}

test_lint_passes_js_that_names_a_directive_in_a_string() {
  repo ts
  file web/a.ts "const banned = 'oxlint-disable';
const example = '// eslint-disable-next-line';
"
  oxlint_files web/a.ts
  git_repo
  run bin/lint
  assert_status 0
}

test_lint_passes_docs_that_mention_directives() {
  repo mixed
  file README.md "Never write \`// oxlint-disable\`, \`/* eslint-disable */\` or \`# ${SHELLCHECK_DISABLE}=SC2086\`.
# ${SHELLCHECK_DISABLE}=SC2086
// oxlint-disable no-console
"
  file docs/lint.txt "# ${SHELLCHECK_DISABLE}=SC2086"
  git_repo
  run bin/lint
  assert_status 0
}

test_lint_passes_a_directive_in_a_file_git_does_not_track() {
  repo ts
  git_repo
  file web/a.ts "// oxlint-disable-next-line no-console"
  file bin/tool "#!/usr/bin/env bash
# ${SHELLCHECK_DISABLE}=SC2086"
  oxlint_files web/a.ts
  run bin/lint
  assert_status 0
}

test_lint_passes_a_tracked_file_deleted_from_the_checkout() {
  repo ts
  file bin/tool "#!/usr/bin/env bash
# ${SHELLCHECK_DISABLE}=SC2086"
  git_repo
  rm bin/tool
  run bin/lint
  assert_status 0
}

test_lint_fails_on_a_shellcheck_directive_in_a_script() {
  repo ruby
  file bin/tool "#!/usr/bin/env bash
# ${SHELLCHECK_DISABLE}=SC2086
echo \$1"
  git_repo
  run bin/lint
  assert_status 1
}

test_lint_lists_a_shellcheck_directive_in_a_script_named_by_its_shebang() {
  repo ruby
  file script/tool "#!/bin/sh
echo \$1 # ${SHELLCHECK_DISABLE}=SC2086"
  git_repo
  run bin/lint
  assert_output "script/tool:2:echo \$1 # ${SHELLCHECK_DISABLE}=SC2086"
}

test_lint_lists_a_shellcheck_directive_in_a_sh_file() {
  repo ruby
  file lib/helpers.sh "  # ${SHELLCHECK_SOURCE}=x.sh disable=SC1091"
  git_repo
  run bin/lint
  assert_output "lib/helpers.sh:1:  # ${SHELLCHECK_SOURCE}=x.sh disable=SC1091"
}

test_lint_passes_a_shellcheck_directive_outside_a_shell_script() {
  repo ruby
  file lib/a.rb "# ${SHELLCHECK_DISABLE}=SC2086"
  file bin/console "#!/usr/bin/env ruby
# ${SHELLCHECK_DISABLE}=SC2086"
  git_repo
  run bin/lint
  assert_status 0
}

test_lint_passes_a_script_that_names_a_shellcheck_directive_in_a_string() {
  repo ruby
  file bin/tool "#!/usr/bin/env bash
echo \"# ${SHELLCHECK_DISABLE}=SC2086 is banned\""
  git_repo
  run bin/lint
  assert_status 0
}

test_lint_passes_a_disable_in_the_shellcheckrc() {
  repo ruby
  file .shellcheckrc "disable=SC2086"
  git_repo
  run bin/lint
  assert_status 0
}

test_lint_lists_the_directives_after_a_linter_fails() {
  repo mixed
  file web/a.ts "// oxlint-disable-next-line no-console"
  oxlint_files web/a.ts
  git_repo
  fails 'bundle exec rake lint*' 'pnpm exec oxlint'
  run bin/lint
  assert_output "web/a.ts:1:// oxlint-disable-next-line no-console"
}

test_lint_with_fix_still_fails_on_a_directive() {
  repo ts
  file web/a.ts "// oxlint-disable-next-line no-console"
  oxlint_files web/a.ts
  git_repo
  run bin/lint --fix
  assert_status 1
}

test_lint_with_paths_skips_the_directive_check() {
  repo ts
  file web/a.ts "// oxlint-disable-next-line no-console"
  git_repo
  run bin/lint web/b.ts
  assert_status 0
}

test_lint_passes_a_ruby_disable_comment_rubocop_reports_itself() {
  repo ruby
  file lib/a.rb "x # rubocop:disable Style/DisableCopsWithinSourceCodeDirective"
  git_repo
  run bin/lint
  assert_status 0
}

test_lint_mixed_only_ts_takes_runner_flags() {
  repo mixed
  run bin/lint --only=ts --quiet
  assert_calls 'pnpm exec oxlint --quiet' 'pnpm exec oxfmt --check'
}
