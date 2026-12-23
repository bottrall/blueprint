#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

skip() {
  summary "Not merging: $*"
  exit 0
}

pr=$(open_pr_number)
[[ -n $pr ]] || skip "no open PR for ${BRANCH}."

work=$(mktemp -d)
gh pr view "$pr" --repo "$REPO" --json labels,statusCheckRollup >"$work/pull-request.json"
git log --fixed-strings --author="$FIXER_EMAIL" --name-only -z --no-renames --ignore-submodules=none --format= \
  "origin/${BASE}..HEAD" >"$work/fixer-files"
git ls-tree -r -z --format='%(objectmode) %(path)' HEAD >"$work/tree"
decision=$(decide merge "$work/pull-request.json" "$work/fixer-files" "$work/tree")
[[ $decision == merge ]] || skip "#${pr}: ${decision#* }."

gh pr merge "$pr" --repo "$REPO" --squash --delete-branch --match-head-commit "$HEAD_SHA"
summary "Merged #${pr}."
