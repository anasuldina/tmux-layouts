# tmux-layouts

Versioned tmux layouts for audit work. Keep session shape in one small YAML
file, then rebuild it the same way on any machine.

## Context

Audit sessions grow ad hoc windows, renamed panes, and half-remembered
commands. This repo records the useful shape: a layout name, window names,
and the first command each pane should run.

## Behaviour

- `bin/tmux-up --list` prints layouts from `config/layouts.yml`.
- `bin/tmux-up <layout>` creates a detached session named after the layout.
- `--session NAME` overrides the session name.
- Every window gets at least one pane; extra panes are split vertically.
- Existing sessions are never reused; the command exits with status 2.
- Config is parsed with Python's standard library; no network calls.

## Usage

```sh
bin/tmux-up --list
bin/tmux-up audit
bin/tmux-up --session audit-2026 audit
tmux attach -t audit-2026
```

Layouts are JSON-compatible YAML so the same file loads with `json.load`.
That keeps the config readable in review diffs and free of extra parsers.

## Caveats

- Pane commands are sent to the shell and are not escaped for every shell.
- The script assumes `tmux` and `python3` are already installed.
- Layouts do not restore scrollback, processes, or environment variables.

## Tests

```sh
tests/run-tests.sh
```