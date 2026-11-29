# shellcheck shell=bash
# Fixtures and assertions for the bin/ tests. Each test function runs in its
# own subshell, in a fresh repo made by `repo`; an assertion that doesn't hold
# prints why and exits that subshell.

# repo ruby|ts|mixed|none: a fresh git repo, isolated from the machine's git
# config, with the bin/ scripts, a Gemfile, a package.json, both or neither,
# made the current directory.
repo() {
  REPO="$WORK/repos/$TEST_NAME"
  mkdir -p "$REPO" "$WORK/stubs"
  cp -R "$BIN" "$REPO/bin"
  cd "$REPO"
  export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
  git init -q -b main
  case $1 in
    ruby) touch Gemfile ;;
    ts) echo '{}' >package.json ;;
    mixed) touch Gemfile && echo '{}' >package.json ;;
    none) ;;
  esac

  cp "$HERE/stub" "$WORK/stubs/bundle"
  cp "$HERE/stub" "$WORK/stubs/pnpm"
  export PATH="$WORK/stubs:$PATH"
  export STUB_LOG="$WORK/repos/$TEST_NAME.calls"
  export STUB_RAKE_TASKS="" STUB_RAKE_FAIL="" STUB_FAIL=""
  export STUB_RUBY_FILES="" STUB_RUBOCOP_FILES="" STUB_OXLINT_FILES="" STUB_ENV=""
  : >"$STUB_LOG"
}

# file path [content]: a file in the repo, with any directories it needs.
file() {
  mkdir -p "$(dirname "$1")"
  printf '%s' "${2:-}" >"$1"
}

# git_repo: commits the repo's files on main, with origin/main at that commit.
git_repo() {
  export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.com
  export GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.com
  commit
  git update-ref refs/remotes/origin/main HEAD
}

commit() {
  git add -A
  git commit -q -m change
}

# rake_tasks task...: the tasks `bundle exec rake -P` lists.
rake_tasks() { export STUB_RAKE_TASKS="$*"; }

# ruby_files file...: the Ruby files RuboCop's default config finds.
ruby_files() { export STUB_RUBY_FILES="$*"; }

# rubocop_files file...: the files RuboCop lints under the repo's config.
rubocop_files() { export STUB_RUBOCOP_FILES="$*"; }

# oxlint_files file...: the files oxlint lints.
oxlint_files() { export STUB_OXLINT_FILES="$*"; }

# stub_env name...: the stubs record these variables, when set, before each
# command line.
stub_env() { export STUB_ENV="$*"; }

# rake_fails status message: `bundle exec rake -P` prints message to stderr and
# exits with status.
rake_fails() { export STUB_RAKE_FAIL="$1 $2"; }

# fails glob...: stub commands matching any glob exit 1.
fails() {
  STUB_FAIL=$(printf '%s\n' "$@")
  export STUB_FAIL
}

# run bin/script [args...]: runs it, keeping its exit status and output.
run() {
  set +e
  OUTPUT=$("$@" 2>&1)
  STATUS=$?
  set -e
}

flunk() {
  printf '%s\n' "$@"
  printf 'output was:\n%s\n' "$OUTPUT"
  exit 1
}

# assert_calls line...: the stubs were called with exactly these command
# lines, in this order (none if no lines are given).
assert_calls() {
  local expected actual
  expected=$(if (($#)); then printf '%s\n' "$@"; fi)
  actual=$(cat "$STUB_LOG")
  if [[ $actual != "$expected" ]]; then
    flunk "expected calls:" "$expected" "actual calls:" "$actual"
  fi
}

assert_status() {
  if [[ $STATUS != "$1" ]]; then flunk "expected exit status $1, got $STATUS"; fi
}

assert_output() {
  if [[ $OUTPUT != *"$1"* ]]; then flunk "expected output to contain: $1"; fi
}
