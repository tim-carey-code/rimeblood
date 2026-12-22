#!/usr/bin/env bash
# The Skarrow balance sweep: runs the fight test's reference bot over N fixed seeds (1..N, so two configs are paired
# seed for seed), 4 at a time, headless and silent, and prints the summary (tools/balance/skarrow_sweep.py).
#   tools/balance/skarrow_sweep.sh 40                      # the game as it is
#   tools/balance/skarrow_sweep.sh 40 pre60 armour=90      # every blow physical (before PR 60), 90 Defence
#   tools/balance/skarrow_sweep.sh 40 miss=0.25 cold=15    # a bot that ignores a quarter of his tells, 15% cold resist
# Knobs (test_skarrow_fight.gd "Balance sweeps"): armour=N (gear Defence, on top of Agility's 30; 25 = the practice
# hero's 55), cold=N (% cold resist), life=N, miss=P, pre60, blood=N (what a Blood Draught heals), moves=id:x,... (scale
# those moves' blows), set=id.key:v (set one number of a move). GODOT=/path/to/godot picks the engine build.
# Logs go to ~/.cache/rimeblood-agents/scratch/skarrow_sweep/<config>/.
set -uo pipefail
cd "$(dirname "$0")/../.."
n=${1:-40}; shift || true
jobs=${JOBS:-4}
name=$(echo "base $*" | tr ' =' '_-')
out="${XDG_CACHE_HOME:-$HOME/.cache}/rimeblood-agents/scratch/skarrow_sweep/$name"
mkdir -p "$out"
rm -f "$out"/*.log   # a rerun with a smaller N must not mix in old results
GODOT=${GODOT:-godot}
export GODOT
seq 1 "$n" | xargs -P "$jobs" -I{} sh -c 'timeout 600 "$GODOT" --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_skarrow_fight.tscn -- seed={} "$@" > "$0/{}.log" 2>&1' "$out" "$@"
python3 tools/balance/skarrow_sweep.py "$out" "$*"
