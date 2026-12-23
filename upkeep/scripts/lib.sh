#!/usr/bin/env bash
shopt -s inherit_errexit

FIXER_EMAIL="deps-fixer@bottrall-deps.invalid"

open_pr_number() {
  gh pr list --repo "$REPO" --head "$BRANCH" --state open --json number --jq '.[0].number // empty'
}

fixer_attempts() {
  git log --fixed-strings --author="$FIXER_EMAIL" --format=%H "origin/${BASE}..HEAD" | wc -l | tr -d ' '
}

fixer_files() {
  git log --fixed-strings --author="$FIXER_EMAIL" --name-only --no-renames --ignore-submodules=none --format= "origin/${BASE}..HEAD" | sort -u | sed '/^$/d'
}

unsafe_files() {
  grep --invert-match --extended-regexp --file=<(printf '%s\n' "$SAFE_PATHS" | sed '/^[[:space:]]*$/d') || (($? == 1))
}

summary() {
  printf '%s\n' "$*" >>"${GITHUB_STEP_SUMMARY:-/dev/stdout}"
}
