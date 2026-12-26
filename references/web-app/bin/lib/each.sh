#!/usr/bin/env bash

run_in_each_part() {
  local script=$1 status=0 part
  shift
  for part in api web; do
    [[ -x $part/bin/$script ]] || continue
    echo "==> $part/bin/$script $*"
    "$part/bin/$script" "$@" || status=1
  done
  return "$status"
}
