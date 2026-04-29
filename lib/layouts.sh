# shellcheck shell=bash
# Helpers for reading versioned tmux layouts and applying them.

die() {
  echo "tmux-up: $1" >&2
  exit "${2:-1}"
}

config_layout_names() {
  local config=$1
  python3 - "$config" <<'PY'
import json
import sys

with open(sys.argv[1], encoding='utf-8') as handle:
    data = json.load(handle)
for name in sorted(data.get('layouts', {})):
    print(name)
PY
}

config_windows() {
  local config=$1 layout=$2
  python3 - "$config" "$layout" <<'PY'
import json
import sys

with open(sys.argv[1], encoding='utf-8') as handle:
    data = json.load(handle)
layout = data.get('layouts', {}).get(sys.argv[2])
if not layout:
    raise SystemExit('unknown layout: ' + sys.argv[2])
for window in layout.get('windows', []):
    print(window['name'])
PY
}

config_panes() {
  local config=$1 layout=$2 window=$3
  python3 - "$config" "$layout" "$window" <<'PY'
import json
import sys

with open(sys.argv[1], encoding='utf-8') as handle:
    data = json.load(handle)
layout = data.get('layouts', {}).get(sys.argv[2])
if not layout:
    raise SystemExit('unknown layout: ' + sys.argv[2])
for item in layout.get('windows', []):
    if item['name'] == sys.argv[3]:
        for command in item.get('panes', []):
            print(command)
        break
else:
    raise SystemExit('unknown window: ' + sys.argv[3])
PY
}

render_plan() {
  local config=$1 layout=$2 session=$3 window command
  echo "session $session"
  while IFS= read -r window; do
    echo "window $window"
    while IFS= read -r command; do
      echo "pane $command"
    done < <(config_panes "$config" "$layout" "$window")
  done < <(config_windows "$config" "$layout")
}

apply_layout() {
  local config=$1 layout=$2 session=$3
  local window command first_window=1 pane_count

  if tmux has-session -t "$session" 2>/dev/null; then
    die "session already exists: $session" 2
  fi

  while IFS= read -r window; do
    if [ "$first_window" -eq 1 ]; then
      tmux new-session -d -s "$session" -n "$window"
      first_window=0
    else
      tmux new-window -t "$session" -n "$window"
    fi
    pane_count=0
    while IFS= read -r command; do
      if [ "$pane_count" -eq 0 ]; then
        tmux send-keys -t "$session:$window" "$command" C-m
      else
        tmux split-window -t "$session:$window"
        tmux send-keys -t "$session:$window" "$command" C-m
      fi
      pane_count=$((pane_count + 1))
    done < <(config_panes "$config" "$layout" "$window")
  done < <(config_windows "$config" "$layout")
}