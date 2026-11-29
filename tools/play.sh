#!/usr/bin/env bash
# The owner's one-command launch: imports assets (needed once after a checkout), then starts the game in a
# window. Agents never run this: it opens a window on the owner's desktop.
#   tools/play.sh                  # the M1 strip (the main scene)
#   tools/play.sh square           # M2's look test: Saltwick's fire square at night (your hero, read-only)
# Extra arguments go to Godot, e.g. `tools/play.sh -- save=off` to play without touching your save.
set -euo pipefail
cd "$(dirname "$0")/.."
scene=()
if [ "${1:-}" = "square" ]; then
	scene=(res://scenes/main/square.tscn)
	shift
fi
godot --headless --path . --import >/dev/null 2>&1 || { echo "import failed: run 'godot --headless --path . --import' to see why"; exit 1; }
exec godot --path . "${scene[@]}" "$@"
