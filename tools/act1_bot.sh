#!/usr/bin/env bash
# The Act 1 road bot (tools/tests/act1_bot.gd): a new level 1 hero walks all of Act 1 twice — the full clear and the
# main road only. Same env isolation as tools/run_tests.sh: XDG_DATA_HOME/XDG_CONFIG_HOME under a mktemp dir in
# $HOME/.cache, so it never touches the owner's saves or settings. The bot writes nothing; Godot may create user dirs
# under the temp home.
#   tools/act1_bot.sh            # the full run, one journey then the other
set -euo pipefail
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GODOT="${GODOT:-}"
if [ -z "$GODOT" ]; then
  GODOT="$HOME/.local/opt/godot-4.7.2/Godot_v4.7.2-stable_linux.x86_64"
  [ -x "$GODOT" ] || GODOT="godot"
fi
HOME_PREFIX="${XDG_ISOLATION_DIR:-$HOME/.cache/rimeblood-agents/scratch}"
TMPHOME="$(mktemp -d "$HOME_PREFIX/act1_bot.XXXXXX")"
trap 'rm -rf "$TMPHOME"' EXIT
export XDG_DATA_HOME="$TMPHOME/data"
export XDG_CONFIG_HOME="$TMPHOME/cfg"
mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME"
cd "$DIR/.."
exec "$GODOT" --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/act1_bot.tscn
