#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

MECHANICAL_NAME="deps-mechanical"
MECHANICAL_EMAIL="deps-mechanical@bottrall-deps.invalid"
FIXER_NAME="riffer-rig fixer"
RIFFER_EXIT_STEP_LIMIT=3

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

apply_patch_of_regular_files() {
  local header path
  git apply --index "$patch" || refuse "the patch doesn't apply to ${BRANCH}"
  staged_changes --raw -z >"$work/raw"
  while IFS= read -r -d '' header && IFS= read -r -d '' path; do
    [[ $header =~ ^:(100644|100755|000000)\ (100644|100755|000000)\ [0-9a-f]+\ [0-9a-f]+\ [AMD]$ ]] ||
      refuse "the patch makes ${path@Q} something other than a regular file"
  done <"$work/raw"
}

checked_changed_files() {
  local files
  files=$(staged_changes --name-only)
  grep -q '^"' <<<"$files" && refuse "the patch uses unusual file names"
  grep -qE '^\.github/' <<<"$files" && refuse "the patch touches .github/"
  [[ $REPO == bottrall/workshop ]] && grep -qE '^upkeep/|^default\.json$' <<<"$files" &&
    refuse "the patch touches workshop's upkeep/ or default.json"
  printf '%s\n' "$files"
}

adds_executable() {
  grep -qz '^:[0-7]* 100755 ' "$work/raw"
}

needs_review() {
  local unsafe=$1
  [[ -n $unsafe ]] || adds_executable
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
  local files
  apply_patch_of_regular_files
  files=$(checked_changed_files)
  [[ $files == rbs_collection.lock.yaml ]] || refuse "a scripted fix may only change rbs_collection.lock.yaml"
  adds_executable && refuse "a scripted fix may not make files executable"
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
  local pr files unsafe attempt agent_exit
  pr=$(ensure_pr)
  attempt=$(($(fixer_attempts) + 1))
  if ((attempt > MAX_ATTEMPTS)); then
    give_up "$pr"
    return 0
  fi
  agent_exit=$(jq -e '.agent_exit | select(. == floor)' "$meta") || refuse "agent_exit isn't an integer"

  if [[ ! -s $patch || ($agent_exit != 0 && $agent_exit != "$RIFFER_EXIT_STEP_LIMIT") ]]; then
    hand_to_human "$pr"
    report "$pr" "Fixer attempt ${attempt}: no usable changes"
    return 0
  fi

  apply_patch_of_regular_files
  files=$(checked_changed_files)
  unsafe=$(unsafe_files <<<"$files")
  needs_review "$unsafe" && turn_off_auto_merge_or_stop "$pr"
  commit_as "$FIXER_NAME" "$FIXER_EMAIL" "chore(deps): fix CI after dependency updates"
  push_branch

  if needs_review "$unsafe"; then
    add_label "$pr" deps-review 1d76db "The deps fixer changed code; review before merging"
    report "$pr" "Fixer attempt ${attempt}: changed code, so this needs your review once CI is green" "$files"
  else
    report "$pr" "Fixer attempt ${attempt}: this merges automatically once CI is green" "$files"
  fi
}

main() {
  local kind pr
  if [[ $ATTEMPT_RESULT != success ]]; then
    pr=$(ensure_pr)
    hand_to_human "$pr"
    gh pr comment "$pr" --repo "$REPO" --body "CI failed and the fix attempt crashed before the agent could finish ([run](${RUN_URL})), so this needs a human." >/dev/null
    summary "The attempt crashed; labelled #${pr} needs-human."
    return 0
  fi

  kind=$(jq -r '.kind' "$meta") || refuse "meta.json is unreadable"

  case $kind in
    mechanical) publish_mechanical ;;
    agent) publish_agent ;;
    gave-up)
      pr=$(ensure_pr)
      give_up "$pr"
      ;;
    no-credentials)
      pr=$(ensure_pr)
      hand_to_human "$pr"
      gh pr comment "$pr" --repo "$REPO" --body "CI failed and the fixer can't run its agent: $(jq -r '.reason' "$meta" | head -c 500)" >/dev/null
      summary "Skipped the agent; labelled #${pr} needs-human."
      ;;
    *) refuse "unknown result kind: ${kind@Q}" ;;
  esac
}

main "$@"
