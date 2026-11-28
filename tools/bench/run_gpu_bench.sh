#!/usr/bin/env bash
# Rimeblood M0 GPU bench. For the owner: run this on your own desktop and paste the summary back.
#
#   tools/bench/run_gpu_bench.sh                  # 1920x1080, about 2 minutes, one window, no sound
#   tools/bench/run_gpu_bench.sh --1440           # the stretch goal: 2560x1440
#
# It imports assets first (a few seconds when nothing changed), then opens ONE game window (V-Sync off, audio
# muted: dummy audio driver), runs 50/100/150/250 enemies under crowd presets a, b and c for 8 seconds each
# with fog, snow and the fire light on, closes itself and prints a short summary. The summary is saved as
# user://bench_gpu.txt and .json (path printed at the end). Leave the window alone while it runs; other programs
# using the GPU (a browser playing video, a game) will lower the numbers.
#
# Agent checks only (numbers meaningless): --quick (2 configs, under a second each), --headless (no window,
# dummy renderer, 16:9 view). Both write user://bench_gpu_check.* and never the owner's bench_gpu.* files.
# Anything after "--" is passed to Godot as extra engine arguments.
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
		--seconds=*) user_args+=("seconds=${1#*=}") ;;
		--out=*) user_args+=("out=${1#*=}") ;;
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
# Always import first (new assets after a pull), silently, and stop if it fails.
echo "Importing assets (silent, no window)..."
import_log="$logdir/import.log"
if ! timeout 600 "$GODOT" --headless --audio-driver Dummy --path . --import >"$import_log" 2>&1; then
	echo "Asset import failed; the bench would run on stale or missing assets. Last lines of $import_log:" >&2
	tail -20 "$import_log" >&2
	exit 1
fi
if [ "$headless" -eq 1 ]; then
	mode_args=(--headless)
	echo "Starting the GPU bench headless (agent check: no window, no real GPU numbers)."
else
	mode_args=(--resolution "$res")
	echo "Starting the GPU bench ($res). A window opens; please don't touch it until it closes."
fi
log=$(mktemp "$logdir/gpu_bench.XXXXXX.log")
set +e
timeout 1200 "$GODOT" --path . --audio-driver Dummy --disable-vsync "${mode_args[@]}" "${engine_args[@]}" \
	res://tools/bench/gpu_bench.tscn -- "${user_args[@]}" >"$log" 2>&1
rc=$?
set -e
txt=$(grep '^GPU_BENCH_TXT ' "$log" | tail -1 | cut -d' ' -f2-)
if [ "$rc" -ne 0 ] || [ -z "$txt" ] || [ ! -f "$txt" ]; then
	echo "The bench did not finish (exit $rc). Last lines of its log ($log):" >&2
	tail -20 "$log" >&2
	exit 1
fi
errors=$(grep -c 'SCRIPT ERROR' "$log" || true)
echo
echo "===== copy from here ====="
cat "$txt"
echo "script errors: $errors"
echo "===== to here ====="
echo
echo "Saved: $txt (and $(grep '^GPU_BENCH_JSON ' "$log" | tail -1 | cut -d' ' -f2-)); full log: $log"
