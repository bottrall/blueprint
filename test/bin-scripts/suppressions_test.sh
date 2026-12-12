# shellcheck shell=bash

test_suppressions_rejects_an_unknown_option() {
  repo none
  run bin/suppressions --fix
  assert_status 2
}

test_suppressions_rejects_more_than_one_base() {
  repo none
  run bin/suppressions origin/main HEAD
  assert_status 2
}

test_suppressions_compares_against_the_base_given() {
  repo none
  git_repo
  git branch base
  file lib/a.rb "x # rubocop:disable Foo"
  commit
  git update-ref refs/remotes/origin/main HEAD
  run bin/suppressions base
  assert_output "lib/a.rb:1:x # rubocop:disable Foo"
}

test_suppressions_without_origin_main_says_so() {
  repo none
  run bin/suppressions
  assert_output "no origin/main to compare against; nothing to do"
}

test_suppressions_without_origin_main_succeeds() {
  repo none
  run bin/suppressions
  assert_status 0
}

test_suppressions_fails_when_git_cannot_find_the_base() {
  repo none
  git_repo
  run bin/suppressions no-such-base
  assert_status 128
}

test_suppressions_skips_suppressions_already_on_the_base() {
  repo none
  git_repo
  file lib/a.rb $'x # rubocop:disable Foo\n'
  commit
  git update-ref refs/remotes/origin/main HEAD
  file lib/a.rb $'x # rubocop:disable Foo\ny = 1\n'
  commit
  run bin/suppressions
  assert_status 0
}

test_suppressions_skips_suppressions_the_base_drops_after_the_branch_leaves_it() {
  repo none
  git_repo
  file lib/a.rb "x # rubocop:disable Foo"
  commit
  git checkout -q -b feature
  file lib/b.rb "y = 1"
  commit
  git checkout -q main
  file lib/a.rb "x = 1"
  commit
  git update-ref refs/remotes/origin/main HEAD
  git checkout -q feature
  run bin/suppressions
  assert_status 0
}

test_suppressions_skips_markdown() {
  repo none
  git_repo
  file docs/guide.md "Never add a rubocop:disable."
  commit
  run bin/suppressions
  assert_status 0
}

test_suppressions_skips_itself() {
  repo none
  git_repo
  echo "# rubocop:todo" >>bin/suppressions
  commit
  run bin/suppressions
  assert_status 0
}

test_suppressions_lists_an_added_line_that_starts_like_a_file_header() {
  repo none
  git_repo
  file notes.txt "++ a # rubocop:todo"
  commit
  run bin/suppressions
  assert_output "notes.txt:1:++ a # rubocop:todo"
}

test_suppressions_numbers_each_added_line_from_its_hunk() {
  repo none
  git_repo
  file lib/a.rb $'one\ntwo\nthree\n'
  commit
  git update-ref refs/remotes/origin/main HEAD
  file lib/a.rb $'one\ntwo\nadded\nx # rubocop:disable Foo\nthree\n'
  commit
  run bin/suppressions
  assert_output "lib/a.rb:4:x # rubocop:disable Foo"
}

test_suppressions_lists_every_marker() {
  repo none
  git_repo
  file lib/a.ts $'// oxlint-disable-next-line\n// eslint-disable-line\n// @ts-expect-error\n// @ts-ignore\n'
  file lib/a.rb $'# rubocop:disable Foo\n# rubocop:todo Foo\nx # steep:ignore\n'
  commit
  run bin/suppressions
  assert_output "lib/a.rb:1:# rubocop:disable Foo
lib/a.rb:2:# rubocop:todo Foo
lib/a.rb:3:x # steep:ignore
lib/a.ts:1:// oxlint-disable-next-line
lib/a.ts:2:// eslint-disable-line
lib/a.ts:3:// @ts-expect-error
lib/a.ts:4:// @ts-ignore"
}

test_suppressions_passes_without_an_added_suppression() {
  repo none
  git_repo
  file lib/a.rb "x = 1"
  commit
  run bin/suppressions
  assert_status 0
}

test_suppressions_fails_when_it_lists_one() {
  repo none
  git_repo
  file lib/a.rb "x # rubocop:disable Foo"
  commit
  run bin/suppressions
  assert_status 1
}

test_suppressions_with_report_passes_when_it_lists_one() {
  repo none
  git_repo
  file lib/a.rb "x # rubocop:disable Foo"
  commit
  run bin/suppressions --report
  assert_status 0
}

test_suppressions_with_report_lists_them() {
  repo none
  git_repo
  file lib/a.rb "x # rubocop:disable Foo"
  commit
  run bin/suppressions --report
  assert_output "lib/a.rb:1:x # rubocop:disable Foo"
}

test_suppressions_names_the_label_that_approves_them() {
  repo none
  git_repo
  file lib/a.rb "x # rubocop:disable Foo"
  commit
  run bin/suppressions
  assert_output "until the PR carries the suppression-approved label"
}
