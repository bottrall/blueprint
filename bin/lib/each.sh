#!/usr/bin/env bash

run_in_each_package() {
  local script=$1 status=0
  shift
  for pkg in packages/rubocop-bottrall packages/oxlint-config upkeep; do
    [[ -x $pkg/bin/$script ]] || continue
    echo "==> ${pkg#packages/}: bin/${script} $*"
    (cd "$pkg" && "bin/${script}" "$@") || status=1
  done
  return "$status"
}
