# shellcheck shell=bash

repo() {
  local stacks=$1
  REPO="$WORK/repos/$TEST_NAME"
  mkdir -p "$REPO" "$WORK/stubs"
  cp -R "$BIN" "$REPO/bin"
  cd "$REPO"
  export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
  git init -q -b main
  case $stacks in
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

file() {
  local path=$1 content=${2:-}
  mkdir -p "$(dirname "$path")"
  printf '%s' "$content" >"$path"
}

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

rake_tasks() { export STUB_RAKE_TASKS="$*"; }

ruby_files() { export STUB_RUBY_FILES="$*"; }

rubocop_files() { export STUB_RUBOCOP_FILES="$*"; }

oxlint_files() { export STUB_OXLINT_FILES="$*"; }

stub_env() { export STUB_ENV="$*"; }

rake_fails() {
  local status=$1 message=$2
  export STUB_RAKE_FAIL="$status $message"
}

fails() {
  STUB_FAIL=$(printf '%s\n' "$@")
  export STUB_FAIL
}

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
