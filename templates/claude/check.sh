#!/usr/bin/env bash
# Check only the components with uncommitted changes (or the ones named): for each, the first Makefile target that
# exists among `check`, else each of `format lint typecheck test` that exists. Prints one line per step and the last
# 40 lines of each failure. Exit 1 if anything failed.
# Usage: .claude/bin/check.sh [--integration] [component ...]
#   --integration: then run `make -C <component> test-integration` where that target exists.
# Written by /labrat:init from labrat's template: adapt component_of() and the steps to this repository.
set -uo pipefail
cd "$(git rev-parse --show-toplevel)"

integration=0
arguments=()
for argument in "$@"; do
  if [ "$argument" = "--integration" ]; then integration=1; else arguments+=("$argument"); fi
done
set -- ${arguments[@]+"${arguments[@]}"}

# The component a changed path belongs to (empty: none).
component_of() {
  case "$1" in
    packages/*/*) echo "$1" | cut -d/ -f1-2 ;;
    */*) echo "${1%%/*}" ;;
  esac
}

if [ $# -gt 0 ]; then
  components=("$@")
else
  components=()
  while IFS= read -r component; do [ -n "$component" ] && components+=("$component"); done < <(
    git status --porcelain --untracked-files=all | sed -E 's/^.. //; s/.* -> //' |
      while IFS= read -r path; do component_of "$path"; done | sort -u |
      while IFS= read -r component; do [ -f "$component/Makefile" ] || [ -f "$component/makefile" ] && echo "$component"; done
  )
fi
[ ${#components[@]} -eq 0 ] && { echo "check: no changed components"; exit 0; }

# One check at a time: parallel sessions would fight over build locks and the CPU, and each would take as long as
# all of them together. mkdir is atomic, and macOS has no flock. A lock whose owner has died is taken over.
lock="$(git rev-parse --git-common-dir)/claude-check.lock"
waiting=0
until mkdir "$lock" 2>/dev/null; do
  owner=$(cat "$lock/pid" 2>/dev/null)
  if [ -n "$owner" ] && ! kill -0 "$owner" 2>/dev/null; then
    rm -rf "$lock"
    continue
  fi
  [ $waiting -eq 0 ] && { echo "check: waiting for another check (pid ${owner:-unknown}) to finish"; waiting=1; }
  sleep 2
done
echo $$ >"$lock/pid"

log=$(mktemp); trap 'rm -f "$log"; rm -rf "$lock"' EXIT
failed=0
run_step() { # label, command...
  local label=$1; shift
  if "$@" >"$log" 2>&1; then
    echo "ok   $label"
  else
    failed=1
    echo "FAIL $label (last 40 lines):"
    tail -n 40 "$log"
  fi
}
# A target defined in the component's makefile or a .mk file next to it (adapt if targets come from elsewhere).
has_target() {
  local file
  for file in "$1"/[Mm]akefile "$1"/*.mk; do
    [ -f "$file" ] && grep -qE "^$2:" "$file" && return 0
  done
  return 1
}

for component in "${components[@]}"; do
  if has_target "$component" check; then
    run_step "$component check" make --no-print-directory -C "$component" check
    continue
  fi
  for verb in format lint typecheck test; do
    has_target "$component" "$verb" && run_step "$component $verb" make --no-print-directory -C "$component" "$verb"
  done
done

if [ $integration -eq 1 ]; then
  for component in "${components[@]}"; do
    has_target "$component" test-integration &&
      run_step "$component integration" make --no-print-directory -C "$component" test-integration
  done
fi
exit $failed
