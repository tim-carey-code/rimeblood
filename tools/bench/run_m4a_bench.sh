#!/usr/bin/env bash
# Rimeblood M4a bench: the road out, the §10 pass rule over the three zones and the Drift Road -> Blackpine edge. For the owner: run this on your own
# desktop and paste the summary back.
#
#   tools/bench/run_m4a_bench.sh                 # 1920x1080, about 15 minutes, one window, no sound
#
# It imports assets first, then opens ONE game window (V-Sync off, audio muted: dummy audio driver) on the M4a world with
# the night look in every zone and its packs. A fresh hero who cannot die walks Saltwick Hold to the gate, the whole of
# Drift Road fighting on the way, over the bridge into Blackpine Wood while it loads, and on to Blackpine's waypoint.
# It closes itself and prints the frame times per zone and for the 60 m round the bridge, and the pass rule
# (95th-percentile frame under 16.6 ms, no frame over 33 ms). Your save is never read or written. The summary is
# saved as user://bench_m4a.txt and .json (path printed at the end). Leave the window alone while it runs.
#
# Agent checks only (numbers meaningless): --quick (short legs), --headless (no window, dummy renderer). Both
# write user://bench_m4a_check.* and never the owner's bench_m4a.* files.
# Anything after "--" is passed to Godot as extra engine arguments.
# A/B runs (perf part 2): --tune=<name>:<value>[,...] sets Tuning values for the run (printed with the results), e.g.
#   tools/bench/run_m4a_bench.sh --tune=hostile_leash_m:40 --out=bench_m4a_leash40
set -euo pipefail
cd "$(dirname "$0")/../.."
GODOT=${GODOT:-godot}
res=1920x1080
user_args=()
engine_args=()
headless=0
while [ $# -gt 0 ]; do
	case "$1" in
		--1440) res=2560x1440 ;;
		--quick) user_args+=(quick=1) ;;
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
if [ "$headless" -eq 1 ]; then
	mode_args=(--headless)
	echo "Starting the M4a bench headless (agent check: no window, no real GPU numbers)."
else
	mode_args=(--resolution "$res")
	echo "Starting the M4a bench ($res). A window opens; please don't touch it until it closes."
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
