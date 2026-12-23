#!/usr/bin/env bash
# Onboards one of your repos, run locally: sets the App secrets, opens a PR
# adding renovate.json and deps.yml, and adds the repo to
# RENOVATE_REPOSITORIES. Needs the App credentials in ~/.config/bottrall-deps
# (written when the App was created). For GitHub to merge Renovate's PRs
# itself, the repo needs "Allow auto-merge" and required status checks.
#
# Usage: upkeep/scripts/onboard.sh <repo> [ci-workflow-file]   (default ci.yml)
set -euo pipefail

owner=bottrall
repo=$owner/$1
ci_file=.github/workflows/${2:-ci.yml}
branch=chore/renovate
config=~/.config/bottrall-deps
tmp=$(mktemp -d)

put() {
  local path=$1 file=$2 message=$3 sha
  sha=$(gh api "repos/$repo/git/trees/$base_sha?recursive=1" --jq ".tree[] | select(.path == \"$path\") | .sha")
  gh api -X PUT "repos/$repo/contents/$path" -f message="$message" -f branch="$branch" \
    -f content="$(base64 <"$file")" ${sha:+-f sha="$sha"} --silent
}

client_id=$(jq -r .client_id "$config/app.json")
gh secret set DEPS_APP_CLIENT_ID --repo "$repo" --body "$client_id"
gh secret set DEPS_APP_PRIVATE_KEY --repo "$repo" <"$config/app.pem"

base_sha=$(gh api "repos/$repo/git/ref/heads/main" --jq .object.sha)
gh api "repos/$repo/git/refs" -f ref="refs/heads/$branch" -f sha="$base_sha" --silent

printf '{\n  "$schema": "https://docs.renovatebot.com/renovate-schema.json",\n  "extends": ["github>%s/workshop"]\n}\n' "$owner" >"$tmp/renovate.json"
put renovate.json "$tmp/renovate.json" "chore: add renovate config"

ci_name=$(gh api "repos/$repo/contents/$ci_file" --jq .content | base64 -d | ruby -ryaml -e 'puts YAML.load($stdin.read).fetch("name")')

cat >"$tmp/deps.yml" <<EOF
# Fixes and merges Renovate's branches when CI finishes on them; the logic
# lives in $owner/workshop.

name: deps

on:
  workflow_run:
    workflows: [$ci_name]
    types: [completed]
    branches: ["renovate/**"]

permissions:
  actions: read
  contents: read
  id-token: write

jobs:
  deps:
    uses: $owner/workshop/.github/workflows/fix.yml@main
    secrets: inherit
EOF
put .github/workflows/deps.yml "$tmp/deps.yml" "chore: add deps workflow"

cat >"$tmp/body.md" <<EOF
Onboards this repo onto [$owner/workshop](https://github.com/$owner/workshop)'s upkeep:

- \`renovate.json\` extends the shared preset: one grouped PR a week for non-major updates, merged automatically once CI passes, plus one for lockfile maintenance that also merges itself once CI passes; majors get their own PR and are never merged automatically.
- \`deps.yml\` calls the shared fixer when CI finishes on a Renovate branch.
EOF
gh pr create --repo "$repo" --base main --head "$branch" --title "chore: onboard onto $owner/workshop" --body-file "$tmp/body.md"

current=$(gh variable list --repo "$owner/workshop" --json name,value --jq '.[] | select(.name == "RENOVATE_REPOSITORIES") | .value')
if [[ ",${current}," != *",${repo},"* ]]; then
  gh variable set RENOVATE_REPOSITORIES --repo "$owner/workshop" --body "${current:+${current},}${repo}"
fi
