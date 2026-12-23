#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

MECHANICAL_NAME="deps-mechanical"
MECHANICAL_EMAIL="deps-mechanical@bottrall-deps.invalid"
FIXER_NAME="riffer-rig fixer"

meta=$IN/meta.json
patch=$IN/patch.diff
work=$(mktemp -d)

refuse() {
  summary "Refused the attempt's output: $*"
  echo "::error::Refused the attempt's output: $*" >&2
  exit 1
}

commit_as() {
  local name=$1 email=$2 message=$3
  git -c user.name="$name" -c user.email="$email" commit --quiet --message "$message"
}

push_branch() {
  git push --quiet "https://x-access-token:${GH_TOKEN}@github.com/${REPO}.git" "HEAD:refs/heads/${BRANCH}"
}

add_label() {
  local pr=$1 label=$2 color=$3 description=$4
  gh label create "$label" --repo "$REPO" --color "$color" --description "$description" --force >/dev/null
  gh pr edit "$pr" --repo "$REPO" --add-label "$label" >/dev/null
}

staged_changes() {
  git diff --cached --no-renames --ignore-submodules=none "$@"
}

apply_and_review_patch() {
  local kind=$1 decision
  git apply --index "$patch" || refuse "the patch doesn't apply to ${BRANCH}"
  staged_changes --raw -z >"$work/changes"
  decision=$(decide "${kind}-patch" "$work/changes")
  [[ $decision != refuse\ * ]] || refuse "${decision#* }"
  printf '%s' "$decision"
}

ensure_pr() {
  local number title
  number=$(open_pr_number)
  if [[ -z $number ]]; then
    title=$(git log --reverse --format=%s "origin/${BASE}..HEAD" | sed -n 1p)
    gh pr create --repo "$REPO" --base "$BASE" --head "$BRANCH" --title "$title" \
      --body "Renovate's update failed CI, so the deps fixer opened this PR to work on it." >/dev/null
    number=$(open_pr_number)
  fi
  printf '%s' "$number"
}

hand_to_human() {
  add_label "$1" needs-human d93f0b "The deps fixer couldn't get this green"
  turn_off_auto_merge_or_stop "$1"
}

turn_off_auto_merge_or_stop() {
  gh pr merge "$1" --repo "$REPO" --disable-auto >/dev/null 2>&1 || true
  [[ $(gh pr view "$1" --repo "$REPO" --json autoMergeRequest --jq '.autoMergeRequest == null') == true ]] && return 0
  add_label "$1" needs-human d93f0b "The deps fixer couldn't get this green"
  summary "Couldn't turn off auto-merge on #${1}, so pushed nothing and labelled it needs-human."
  echo "::error::Couldn't turn off auto-merge on #${1}" >&2
  exit 1
}

report() {
  local pr=$1 heading=$2 files=${3:-}
  {
    printf '### %s\n\n' "$heading"
    [[ $(jq -r '.agent_exit' "$meta") == 0 ]] ||
      printf '**The run ended before the agent finished.** riffer gave the reason: %s. The last message, which may be mid-thought:\n\n' \
        "$(jq -r '.reason[:500]' "$meta")"
    head -c 50000 "$IN/reply.md"
    printf '\n\n'
    [[ -n $files ]] && printf '**Files changed:**\n\n%s\n\n' "$(jq -rR '"- `\(.)`"' <<<"$files")"
    printf '<sub>%s · reasoning %s · riffer exit %s · usage <code>%s</code></sub>\n' \
      "$MODEL" "$REASONING" "$(jq -r '.agent_exit // "-"' "$meta")" "$(jq -c '.usage // {}' "$meta")"
  } >"$work/comment.md"
  gh pr comment "$pr" --repo "$REPO" --body-file "$work/comment.md" >/dev/null
  cat "$work/comment.md" >>"${GITHUB_STEP_SUMMARY:-/dev/stdout}"
}

publish_mechanical() {
  apply_and_review_patch mechanical >/dev/null
  commit_as "$MECHANICAL_NAME" "$MECHANICAL_EMAIL" "chore(deps): update rbs collection lockfile"
  push_branch
  summary "Pushed a scripted fix: updated rbs_collection.lock.yaml."
}

give_up() {
  hand_to_human "$1"
  gh pr comment "$1" --repo "$REPO" --body "CI is still failing after $(fixer_attempts) fixer attempts, so this needs a human." >/dev/null
  summary "Gave up; labelled #${1} needs-human."
}

publish_agent() {
  local pr=$1 attempt=$2 decision files
  decision=$(apply_and_review_patch agent)
  files=$(staged_changes --name-only)
  [[ $decision != review ]] || turn_off_auto_merge_or_stop "$pr"
  commit_as "$FIXER_NAME" "$FIXER_EMAIL" "chore(deps): fix CI after dependency updates"
  push_branch

  if [[ $decision == review ]]; then
    add_label "$pr" deps-review 1d76db "The deps fixer changed code; review before merging"
    report "$pr" "Fixer attempt ${attempt}: changed code, so this needs your review once CI is green" "$files"
  else
    report "$pr" "Fixer attempt ${attempt}: this merges automatically once CI is green" "$files"
  fi
}

main() {
  local pr attempts decision
  if [[ $ATTEMPT_RESULT != success ]]; then
    pr=$(ensure_pr)
    hand_to_human "$pr"
    gh pr comment "$pr" --repo "$REPO" --body "CI failed and the fix attempt crashed before the agent could finish ([run](${RUN_URL})), so this needs a human." >/dev/null
    summary "The attempt crashed; labelled #${pr} needs-human."
    return 0
  fi

  attempts=$(fixer_attempts)
  decision=$(decide attempt "$meta" "$patch" "$attempts")
  case $decision in
    refuse\ *) refuse "${decision#* }" ;;
    mechanical)
      publish_mechanical
      return 0
      ;;
  esac

  pr=$(ensure_pr)
  case $decision in
    agent) publish_agent "$pr" "$((attempts + 1))" ;;
    unusable)
      hand_to_human "$pr"
      report "$pr" "Fixer attempt $((attempts + 1)): no usable changes"
      ;;
    gave-up) give_up "$pr" ;;
    no-credentials)
      hand_to_human "$pr"
      gh pr comment "$pr" --repo "$REPO" --body "CI failed and the fixer can't run its agent: $(jq -r '.reason' "$meta" | head -c 500)" >/dev/null
      summary "Skipped the agent; labelled #${pr} needs-human."
      ;;
  esac
}

main "$@"
