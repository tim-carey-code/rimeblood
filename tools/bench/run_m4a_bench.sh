#!/usr/bin/env bash
# Rimeblood M4a bench: the road out, the §10 pass rule over the three zones and the Drift Road -> Blackpine edge. For the owner: run this on your own
# desktop and paste the summary back.
#
#   tools/bench/run_m4a_bench.sh                 # realistic mode, 1920x1080, about 15 minutes, one window, no sound
#   tools/bench/run_m4a_bench.sh --stress        # the worst-case pile (the bench as it was before v3); not the pass/fail run
#   tools/bench/run_m4a_bench.sh --falls         # the Falls Road route: the practice hero from the Mill Head gate down the
#                                                # Falls Road (main line and the Cutters' Track loop) to the Mirewold edge;
#                                                # writes bench_falls.*
#
# It imports assets first, then opens ONE game window (V-Sync off, audio muted: dummy audio driver) on the M4a world with
# the night look in every zone and its packs. A fresh hero walks Saltwick Hold to the gate, the whole of Drift Road
# fighting on the way, over the bridge into Blackpine Wood while it loads, and on to Blackpine's waypoint.
#   Realistic (the default, the pass/fail run): he can die, has a kit for each zone's level band and fights what
#   reaches him before walking on, so the crowd round him is what a player meets. The summary prints the awake crowd
#   and the kill rate per zone against GAME_PLAN §7 and says UNREPRESENTATIVE if they are far from it.
#   --stress: he cannot die, stays level 1-3 and fights 2 s in every 3 while walking on, so 100+ enemies pile up
#   behind him. Labelled STRESS; saved as bench_m4a_stress.*.
# It closes itself and prints the frame times per zone and for the 60 m round the bridge, and the pass rule
# (95th-percentile frame under 16.6 ms, no frame over 33 ms). Your save is never read or written. The summary is
# saved as user://bench_m4a.txt and .json, with one row per frame in bench_m4a.csv (paths printed at the end; how to
# read the CSV: docs/PERF_RESULTS.md "Bench v3"). Leave the window alone while it runs.
#
#   tools/bench/run_m4a_bench.sh --whiteout      # M4d: the same with Blackpine Wood's Whiteout on for the whole run
#
# Agent checks only (numbers meaningless): --quick (short legs), --headless (no window, dummy renderer). Both
# write user://bench_m4a_check.* (bench_m4a_stress_check.* with --stress, bench_falls_check.* with --falls) and
# never the owner's files.
# Anything after "--" is passed to Godot as extra engine arguments.
# A/B runs: --tune=<name>:<value>[,...] sets Tuning values for the run (printed with the results), e.g.
#   tools/bench/run_m4a_bench.sh --tune=enemy_one_surface:0 --out=bench_m4a_twosurf
set -euo pipefail
cd "$(dirname "$0")/../.."
GODOT=${GODOT:-godot}
res=1920x1080
user_args=()
engine_args=()
headless=0
stress=0
falls=0
while [ $# -gt 0 ]; do
	case "$1" in
		--1440) res=2560x1440 ;;
		--quick) user_args+=(quick=1) ;;
		--whiteout) user_args+=(whiteout=on whiteout_left=1200) ;;
		--stress) user_args+=(mode=stress); stress=1 ;;
		--falls) user_args+=(falls=1); falls=1 ;;
		--headless) headless=1 ;;
		--out=*) user_args+=("out=${1#*=}") ;;
		--tune=*) user_args+=("tune=${1#*=}") ;;
		--) shift; engine_args+=("$@"); break ;;
		*) echo "unknown option: $1 (see the top of $0)" >&2; exit 2 ;;
	esac
	shift
done
if ! command -v "$GODOT" >/dev/null; then
	echo "Godot not found (expected '$GODOT' on PATH; set GODOT=/path/to/godot)." >&2
	exit 1
fi
logdir="${XDG_CACHE_HOME:-$HOME/.cache}/rimeblood"
mkdir -p "$logdir"
echo "Importing assets (silent, no window)..."
import_log="$logdir/import.log"
if ! timeout 600 "$GODOT" --headless --audio-driver Dummy --path . --import >"$import_log" 2>&1; then
	echo "Asset import failed; the bench would run on stale or missing assets. Last lines of $import_log:" >&2
	tail -20 "$import_log" >&2
	exit 1
fi
user_args+=("expect=$res")
commit=$(git rev-parse --short HEAD 2>/dev/null || echo unknown)
branch=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo unknown)
if [ -n "$(git status --porcelain --untracked-files=no 2>/dev/null)" ]; then commit="$commit+local-edits"; fi
bench_name="M4a bench"
if [ "$falls" -eq 1 ]; then bench_name="Falls Road bench"; fi
if [ "$headless" -eq 1 ]; then
	mode_args=(--headless)
	echo "Starting the $bench_name headless (agent check: no window, no real GPU numbers)."
elif [ "$stress" -eq 1 ]; then
	mode_args=(--resolution "$res")
	echo "Starting the $bench_name, STRESS mode ($res). A window opens; please don't touch it until it closes."
else
	mode_args=(--resolution "$res")
	echo "Starting the $bench_name ($res). A window opens; please don't touch it until it closes."
fi
log=$(mktemp "$logdir/m4a_bench.XXXXXX.log")
set +e
timeout 2400 "$GODOT" --path . --audio-driver Dummy --disable-vsync "${mode_args[@]}" "${engine_args[@]}" \
	res://tools/bench/m4a_bench.tscn -- "${user_args[@]}" >"$log" 2>&1
rc=$?
set -e
txt=$(grep '^M4A_BENCH_TXT ' "$log" | tail -1 | cut -d' ' -f2-)
if [ "$rc" -ne 0 ] || [ -z "$txt" ] || [ ! -f "$txt" ]; then
	echo "The bench did not finish (exit $rc). Last lines of its log ($log):" >&2
	tail -20 "$log" >&2
	exit 1
fi
errors=$(grep -c 'SCRIPT ERROR' "$log" || true)
echo
echo "===== copy from here ====="
echo "Code: $branch @ $commit ($(pwd))"
cat "$txt"
echo "script errors: $errors"
echo "===== to here ====="
echo
echo "Saved: $txt (and $(grep '^M4A_BENCH_JSON ' "$log" | tail -1 | cut -d' ' -f2-)); full log: $log"
echo "Per-frame trace (one row a frame): $(grep '^M4A_BENCH_CSV ' "$log" | tail -1 | cut -d' ' -f2-)"
