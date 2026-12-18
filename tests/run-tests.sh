#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=../lib/layouts.sh
. "$ROOT_DIR/lib/layouts.sh"
CONFIG="$ROOT_DIR/config/layouts.yml"
failures=0

check() {
  local name=$1 expected=$2 actual=$3
  if [ "$expected" != "$actual" ]; then
    echo "not ok - $name" >&2
    echo "expected: $expected" >&2
    echo "actual: $actual" >&2
    failures=$((failures + 1))
  else
    echo "ok - $name"
  fi
}

layouts=$(config_layout_names "$CONFIG" | paste -sd ' ' -)
check "layout names" "audit deploy triage" "$layouts"

windows=$(config_windows "$CONFIG" "audit" | paste -sd ' ' -)
check "audit windows" "scope checks report" "$windows"

panes=$(config_panes "$CONFIG" "deploy" "observe" | paste -sd '|' -)
check "deploy observe panes" "echo deploy: watch logs|echo deploy: keep rollback ready" "$panes"

plan=$(render_plan "$CONFIG" "triage" "triage-test")
expected_plan="session triage-test
window inbox
pane echo triage: sort incoming notes
window decide
pane echo triage: mark owner and next step"
check "render plan" "$expected_plan" "$plan"

dry_plan=$("$ROOT_DIR/bin/tmux-up" --config "$CONFIG" --session dry-run-test --dry-run triage)
expected_dry="session dry-run-test
window inbox
pane echo triage: sort incoming notes
window decide
pane echo triage: mark owner and next step"
check "dry run plan" "$expected_dry" "$dry_plan"

if [ "$failures" -ne 0 ]; then
  exit 1
fi
echo "all tests passed"