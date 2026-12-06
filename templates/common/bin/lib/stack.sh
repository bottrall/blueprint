# shellcheck shell=bash

SCRIPT="bin/$(basename "$0")"

fail() {
  echo "$SCRIPT: $*" >&2
  exit 2
}

not_applicable() {
  echo "$SCRIPT: $*; nothing to do"
  exit 0
}

skip_stack() {
  echo "$SCRIPT: $*; skipping"
}

has_ruby() { [[ -f Gemfile ]]; }
has_ts() { [[ -f package.json ]]; }
has_vite_config() { compgen -G 'vite.config.*' >/dev/null; }

list_rake_tasks() { bundle exec rake -P; }

has_rake_task() {
  local task=$1 rake_tasks=$2
  grep -qx "rake $task" <<<"$rake_tasks"
}

parse_args() {
  local mode=$1 value_flags=" "
  shift
  while [[ $1 != -- ]]; do
    value_flags+="$1 "
    shift
  done
  shift

  ONLY=""
  PATHS=()
  FLAGS=()
  while (($#)); do
    case $1 in
      --only=ruby | --only=ts) ONLY=${1#--only=} ;;
      --only=*) fail "--only takes ruby or ts, not '${1#--only=}'" ;;
      -*)
        FLAGS+=("$1")
        if [[ $value_flags == *" $1 "* ]] && (($# > 1)); then
          FLAGS+=("$2")
          shift
        fi
        ;;
      *)
        if [[ $mode == paths ]]; then
          PATHS+=("$1")
        else
          FLAGS+=("$1")
        fi
        ;;
    esac
    shift
  done
}

select_stacks() {
  local stack_of_path=${1:-} path stack
  STACKS=()
  RUBY_PATHS=()
  TS_PATHS=()

  if ! has_ruby && ! has_ts; then
    not_applicable "no Gemfile or package.json"
  fi

  if [[ -n $ONLY ]]; then
    require_stack "$ONLY"
    STACKS=("$ONLY")
  elif has_ruby && has_ts && ((${#PATHS[@]})); then
    for path in "${PATHS[@]}"; do
      stack=$("$stack_of_path" "$path") ||
        fail "can't tell whether $path is Ruby or TS; pass --only=ruby or --only=ts"
      if [[ $stack == ruby ]]; then RUBY_PATHS+=("$path"); else TS_PATHS+=("$path"); fi
    done
    if ((${#RUBY_PATHS[@]})); then STACKS+=(ruby); fi
    if ((${#TS_PATHS[@]})); then STACKS+=(ts); fi
  elif has_ruby && has_ts; then
    STACKS=(ruby ts)
  elif has_ruby; then
    STACKS=(ruby)
  else
    STACKS=(ts)
  fi

  if ((${#STACKS[@]} == 1)) && ((${#PATHS[@]})); then
    if [[ ${STACKS[0]} == ruby ]]; then RUBY_PATHS=("${PATHS[@]}"); else TS_PATHS=("${PATHS[@]}"); fi
  fi

  if ((${#FLAGS[@]})) && ((${#STACKS[@]} != 1)); then
    fail "${FLAGS[*]} can only go to one stack's runner; pass --only=ruby or --only=ts"
  fi
}

require_stack() {
  case $1 in
    ruby) has_ruby || fail "--only=ruby, but there's no Gemfile" ;;
    ts) has_ts || fail "--only=ts, but there's no package.json" ;;
  esac
}

run_stacks() {
  local stack code status=0
  for stack in "$@"; do
    if (($# > 1)); then echo "$SCRIPT: $stack" >&2; fi
    set +e
    (
      set -e
      "run_$stack"
    )
    code=$?
    set -e
    if ((code != 0)); then
      echo "$SCRIPT: $stack failed (exit $code)" >&2
      status=$code
    fi
  done
  return "$status"
}
