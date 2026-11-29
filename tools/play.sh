#!/usr/bin/env bash
# The owner's one-command launch: imports assets (needed once after a checkout), then starts the game in a
# window. Agents never run this: it opens a window on the owner's desktop.
#   tools/play.sh                  # the M1 strip (the main scene)
#   tools/play.sh square           # M2's look test: Saltwick's fire square at night (your hero, read-only)
#   tools/play.sh gear             # M3: the square with a fresh, unsaved hero and the M3 gear in his backpack
#   tools/play.sh hound            # M3: the Sledge-Hound clip viewer (keys 1-8, d-pad or arrows, A / Enter replays)
# Extra arguments go to Godot, e.g. `tools/play.sh -- save=off` to play without touching your save.
set -euo pipefail
cd "$(dirname "$0")/.."
scene=()
case "${1:-}" in
	square) scene=(res://scenes/main/square.tscn); shift ;;
	gear) scene=(res://scenes/main/square.tscn); shift; set -- "$@" -- gear ;;
	hound) scene=(res://scenes/viewer/hound_viewer.tscn); shift ;;
esac
godot --headless --path . --import >/dev/null 2>&1 || { echo "import failed: run 'godot --headless --path . --import' to see why"; exit 1; }
exec godot --path . "${scene[@]}" "$@"
