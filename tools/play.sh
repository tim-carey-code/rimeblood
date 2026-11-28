#!/usr/bin/env bash
# The owner's one-command launch: imports assets (needed once after a checkout), then starts the game in a
# window (the M1a strip). Extra arguments go to Godot, e.g. `tools/play.sh -- save=off` to play without
# touching your save. Agents never run this: it opens a window on the owner's desktop.
#   tools/play.sh
set -euo pipefail
cd "$(dirname "$0")/.."
godot --headless --path . --import >/dev/null 2>&1 || { echo "import failed: run 'godot --headless --path . --import' to see why"; exit 1; }
exec godot --path . "$@"
