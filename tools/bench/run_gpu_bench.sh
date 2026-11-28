#!/usr/bin/env bash
# Rimeblood M0 GPU bench. For the owner: run this once on your own desktop and paste the summary back.
#
#   tools/bench/run_gpu_bench.sh                  # 1920x1080, about 3 minutes, one window, no sound
#   tools/bench/run_gpu_bench.sh --1440           # the stretch goal: 2560x1440
#
# It opens ONE game window (V-Sync off, audio muted: dummy audio driver), runs 50/100/150/250 enemies under
# crowd presets a, b and c for 8 seconds each with fog, snow and the fire light on, then closes itself and
# prints a short summary. The summary is also saved (path printed at the end). Leave the window alone while it
# runs; other programs using the GPU (a browser playing video, a game) will lower the numbers.
#
# Agent checks only (numbers meaningless): --quick (2 configs, under a second each), --headless (no window,
# dummy renderer). Anything after "--" is passed to Godot as extra engine arguments.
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
# Import assets first if this checkout has never been opened (silent, no window).
if [ ! -f .godot/global_script_class_cache.cfg ]; then
	echo "First run: importing assets (about a minute)..."
	"$GODOT" --headless --audio-driver Dummy --path . --import >/dev/null 2>&1 || true
fi
mode_args=(--resolution "$res")
[ "$headless" -eq 1 ] && mode_args=(--headless)
echo "Starting the GPU bench ($res). A window opens; please don't touch it until it closes."
logdir="${XDG_CACHE_HOME:-$HOME/.cache}/rimeblood"
mkdir -p "$logdir"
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
