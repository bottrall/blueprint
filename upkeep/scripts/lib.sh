#!/usr/bin/env bash
shopt -s inherit_errexit

FIXER_EMAIL="deps-fixer@bottrall-deps.invalid"

open_pr_number() {
  gh pr list --repo "$REPO" --head "$BRANCH" --state open --json number --jq '.[0].number // empty'
}

fixer_attempts() {
  git log --fixed-strings --author="$FIXER_EMAIL" --format=%H "origin/${BASE}..HEAD" | wc -l | tr -d ' '
}

decide() {
  ruby "$(dirname "${BASH_SOURCE[0]}")/decide.rb" "$@"
}

summary() {
  printf '%s\n' "$*" >>"${GITHUB_STEP_SUMMARY:-/dev/stdout}"
}
