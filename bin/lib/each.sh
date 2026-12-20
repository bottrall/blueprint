#!/usr/bin/env bash
# shellcheck source=../../templates/common/bin/lib/directives.sh
source templates/common/bin/lib/directives.sh

run_in_each_package() {
  local script=$1 status=0
  shift
  for pkg in ruby typescript; do
    echo "==> ${pkg}: bin/${script} $*"
    (cd "$pkg" && "bin/${script}" "$@") || status=1
  done
  return "$status"
}

run_starter_bin_tests() {
  test/bin-scripts/run
}

check_directives_outside_packages() {
  check_inline_directives . ':(exclude)ruby' ':(exclude)typescript'
}
