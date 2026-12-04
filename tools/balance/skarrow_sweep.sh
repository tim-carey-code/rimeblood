#!/usr/bin/env bash
# The Skarrow balance sweep: runs the fight test's reference bot over N fixed seeds (1..N, so two configs are paired
# seed for seed), 4 at a time, headless and silent, and prints the summary (tools/balance/skarrow_sweep.py).
#   tools/balance/skarrow_sweep.sh 40                      # the game as it is
#   tools/balance/skarrow_sweep.sh 40 pre60 armour=90      # every blow physical (before PR 60), 90 Defence
#   tools/balance/skarrow_sweep.sh 40 miss=0.25 cold=15    # a bot that ignores a quarter of his tells, 15% cold resist
# Knobs: armour=N (Defence), cold=N (% cold resist), life=N, miss=P, pre60 (test_skarrow_fight.gd "Balance sweeps").
# Logs go to ~/.cache/rimeblood-agents/scratch/skarrow_sweep/<config>/.
set -uo pipefail
cd "$(dirname "$0")/../.."
n=${1:-40}; shift || true
jobs=${JOBS:-4}
name=$(echo "base $*" | tr ' =' '_-')
out="${XDG_CACHE_HOME:-$HOME/.cache}/rimeblood-agents/scratch/skarrow_sweep/$name"
mkdir -p "$out"
seq 1 "$n" | xargs -P "$jobs" -I{} sh -c 'timeout 600 godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_skarrow_fight.tscn -- seed={} "$@" > "$0/{}.log" 2>&1' "$out" "$@"
python3 tools/balance/skarrow_sweep.py "$out" "$*"
