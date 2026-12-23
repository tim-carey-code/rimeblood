#!/usr/bin/env bash
# The Act 1 road bot (tools/tests/act1_bot.gd): a new level 1 hero walks all of Act 1 twice — the full clear and the
# main road only. Isolates XDG_DATA_HOME/XDG_CONFIG_HOME under a mktemp dir in
# $HOME/.cache/rimeblood-agents/scratch (tools/run_tests.sh sets no XDG of its own: run it under the same env, or
# set XDG_DATA_HOME/XDG_CONFIG_HOME yourself), so the bot never touches the owner's saves or settings. The bot writes
# nothing; Godot may create user dirs under the temp home. A wall-clock timeout of 5400 s (the header's
# `## timeout`, overridable with ACT1_BOT_TIMEOUT) bounds a stuck run.
#   tools/act1_bot.sh            # the full run, one journey then the other
set -euo pipefail
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GODOT="${GODOT:-}"
if [ -z "$GODOT" ]; then
  GODOT="$HOME/.local/opt/godot-4.7.2/Godot_v4.7.2-stable_linux.x86_64"
  [ -x "$GODOT" ] || GODOT="godot"
fi
HOME_PREFIX="${XDG_ISOLATION_DIR:-$HOME/.cache/rimeblood-agents/scratch}"
mkdir -p "$HOME_PREFIX"
TMPHOME="$(mktemp -d "$HOME_PREFIX/act1_bot.XXXXXX")"
trap 'rm -rf "$TMPHOME"' EXIT
export XDG_DATA_HOME="$TMPHOME/data"
export XDG_CONFIG_HOME="$TMPHOME/cfg"
mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME"
cd "$DIR/.."
# no exec: the shell must stay alive for the EXIT trap that removes TMPHOME
set +e
timeout -k 10 "${ACT1_BOT_TIMEOUT:-5400}" "$GODOT" --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/act1_bot.tscn
rc=$?
exit "$rc"
