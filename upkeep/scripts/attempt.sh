#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

work=$(mktemp -d)
agent_env=(env -u ACTIONS_TOKEN -u ACTIONS_ID_TOKEN_REQUEST_TOKEN -u ACTIONS_ID_TOKEN_REQUEST_URL)

github_identity_token() {
  curl -fsS -H "Authorization: Bearer ${ACTIONS_ID_TOKEN_REQUEST_TOKEN}" \
    "${ACTIONS_ID_TOKEN_REQUEST_URL}&audience=https://api.anthropic.com" | jq -r '.value // empty'
}

summarize_identity_claims() {
  local claims
  claims=$(jq -rR 'split(".")[1] | gsub("-"; "+") | gsub("_"; "/") | @base64d | fromjson
    | {sub, aud, repository_owner, ref, event_name, job_workflow_ref}') || return 0
  summary "Identity token claims:"$'\n\n```json\n'"${claims}"$'\n```'
  printf 'Identity token claims: %s\n' "$(jq -c . <<<"$claims")" >&2
}

token_exchange_request() {
  jq -Rc '{
    grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
    assertion: .,
    federation_rule_id: env.ANTHROPIC_FEDERATION_RULE_ID,
    organization_id: env.ANTHROPIC_ORGANIZATION_ID,
    service_account_id: env.ANTHROPIC_SERVICE_ACCOUNT_ID,
    workspace_id: env.ANTHROPIC_WORKSPACE_ID
  } | with_entries(select(.value != null and .value != ""))'
}

exchange_anthropic_token() {
  local identity response
  identity=$(github_identity_token) && [[ -n $identity ]] || return 1
  if [[ ${1:-} == --summarize ]]; then
    summarize_identity_claims <<<"$identity"
  fi
  response=$(token_exchange_request <<<"$identity" |
    curl -fsS https://api.anthropic.com/v1/oauth/token -H 'content-type: application/json' --data-binary @-) || return 1
  jq -j '.access_token // empty' <<<"$response" >"${ANTHROPIC_TOKEN_FILE}.next"
  [[ -s ${ANTHROPIC_TOKEN_FILE}.next ]] || return 1
  mv "${ANTHROPIC_TOKEN_FILE}.next" "$ANTHROPIC_TOKEN_FILE"
  jq -r '(.expires_in // 60) | floor' <<<"$response" 2>/dev/null || echo 60
}

keep_anthropic_token_fresh() {
  local lifetime=$1 minimum_wait=30 lifetime_after_failure=60
  while sleep $((lifetime / 2 > minimum_wait ? lifetime / 2 : minimum_wait)); do
    lifetime=$(exchange_anthropic_token) || lifetime=$lifetime_after_failure
  done
}

anthropic_credentials() {
  local name lifetime
  for name in ANTHROPIC_ORGANIZATION_ID ANTHROPIC_FEDERATION_RULE_ID ANTHROPIC_SERVICE_ACCOUNT_ID ANTHROPIC_WORKSPACE_ID ANTHROPIC_API_KEY; do
    [[ -n ${!name:-} ]] || unset "$name"
  done

  if [[ -n ${ANTHROPIC_FEDERATION_RULE_ID:-} ]]; then
    [[ -n ${ACTIONS_ID_TOKEN_REQUEST_URL:-} ]] || {
      credentials_problem="Federation is configured, but the calling workflow doesn't grant \`id-token: write\`."
      return 1
    }
    export ANTHROPIC_TOKEN_FILE=$work/anthropic-token
    lifetime=$(exchange_anthropic_token --summarize) || {
      credentials_problem="Couldn't exchange a GitHub identity token for an Anthropic token; the Console's authentication history for the federation rule says why."
      return 1
    }
    keep_anthropic_token_fresh "$lifetime" >/dev/null 2>&1 &
    refresher=$!
    trap 'kill "$refresher" 2>/dev/null || true' EXIT
    agent_env+=(ANTHROPIC_API_KEY=unused-see-ANTHROPIC_TOKEN_FILE)
    return 0
  fi

  [[ -n ${ANTHROPIC_API_KEY:-} ]] || {
    credentials_problem="No Anthropic credentials are configured (federation inputs or an ANTHROPIC_API_KEY secret)."
    return 1
  }
}

keep_installs_out_of_the_patch() {
  printf '%s\n' /vendor/ /node_modules/ /.riffer/ /tmp/ >>"$(git rev-parse --git-path info/exclude)"
}

commit_setup_changes() {
  branch_commit=$(git rev-parse HEAD)
  git add --all
  git -c user.name=baseline -c user.email=baseline@invalid commit --quiet --allow-empty --no-verify --message baseline
}

write_patch() {
  local files
  git add --all
  mapfile -d '' -t files < <(git diff --cached --name-only --no-renames -z HEAD)
  if ((${#files[@]} == 0)); then
    : >"$OUT/patch.diff"
    return 0
  fi
  git --literal-pathspecs diff --cached --binary "$branch_commit" -- "${files[@]}" >"$OUT/patch.diff"
}

write_context() {
  local fence='```'
  git diff "origin/${BASE}...origin/${BRANCH}" -- Gemfile Gemfile.lock '*.gemspec' package.json >"$work/dependencies.diff"
  {
    printf '## Failed CI log\n\n%s\n' "$fence"
    GH_TOKEN=$ACTIONS_TOKEN gh run view "$RUN_ID" --repo "$REPO" --log-failed | tail -c 60000
    printf '\n%s\n\n## Dependency changes\n\n%s\n' "$fence" "$fence"
    git diff --stat "origin/${BASE}...origin/${BRANCH}"
    head -c 40000 "$work/dependencies.diff"
    printf '\n%s\n' "$fence"
  } >"$work/context.md"
}

install_riffer() {
  gem install riffer-rig --no-document --silent
  mkdir -p ~/.riffer
  jq -n --arg catalog "$TOOLING/riffer/models.json" '{catalog_files: [$catalog]}' >~/.riffer/settings.json
  cp "$TOOLING/riffer/rig.rb" ~/.riffer/rig.rb
}

run_agent() {
  set +e
  "${agent_env[@]}" \
    riffer -p --no-save --json \
      --model "anthropic/${MODEL}" --reasoning "$REASONING" --max-steps "$MAX_STEPS" \
      "$(cat "$TOOLING/prompts/fix.md")" <"$work/context.md" >"$work/riffer.ndjson" 2>"$OUT/riffer.stderr"
  agent_exit=$?
  set -e

  jq -rs '
    ([.[] | select(.type == "text_done")] | last | .content)
    // "(no reply)"' "$work/riffer.ndjson" >"$OUT/reply.md"
  agent_end_reason=$(jq -rs '
    [.[] | select(.type == "turn_end" or .type == "error" or .type == "notify")] | last
    | .stop_reason // .message // "none given"' "$work/riffer.ndjson")
  agent_usage=$(jq -cs '[.[] | select(.type == "turn_end")] | last | .usage // {}' "$work/riffer.ndjson")
}

finish() {
  local kind=$1 reason=${2:-}
  jq -n --arg kind "$kind" --arg reason "$reason" \
    --argjson agent_exit "${agent_exit:-null}" --argjson usage "${agent_usage:-null}" \
    '{kind: $kind, reason: $reason, agent_exit: $agent_exit, usage: $usage}' >"$OUT/meta.json"
  summary "Attempt result: ${kind}${reason:+ (${reason})}"
}

main() {
  mkdir -p "$OUT"
  : >"$OUT/patch.diff"
  : >"$OUT/reply.md"

  [[ -x bin/setup ]] && bin/setup
  keep_installs_out_of_the_patch
  commit_setup_changes

  if [[ -f rbs_collection.yaml ]] && bundle exec rbs collection update && ! git diff --quiet "$branch_commit" -- rbs_collection.lock.yaml; then
    write_patch
    finish mechanical
    return 0
  fi
  git checkout --quiet -- .

  attempts=$(fixer_attempts)
  if ((attempts >= MAX_ATTEMPTS)); then
    finish gave-up
    return 0
  fi

  if ! anthropic_credentials; then
    finish no-credentials "$credentials_problem"
    return 0
  fi

  [[ -x bin/generate ]] && bin/generate
  write_context
  install_riffer
  run_agent
  write_patch
  finish agent "$agent_end_reason"
}

main "$@"
