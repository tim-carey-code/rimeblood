#!/usr/bin/env bash
# M0 CPU bench suite: every enemy count under every crowd preset, one headless silent run each, then one
# combined table (markdown) on stdout. Takes about 1.5 minutes (24 runs).
#   tools/bench/run_cpu_bench.sh                       # counts 50 100 150 250, presets a a_tree b c c_only off
#   COUNTS="150" PRESETS="a c" tools/bench/run_cpu_bench.sh
#   FRAMES=300 tools/bench/run_cpu_bench.sh            # shorter runs
# Raw per-run JSON lines go to $OUT (default ~/.cache/rimeblood-agents/scratch/rimeblood-bench/cpu_<time>.jsonl).
set -uo pipefail
cd "$(dirname "$0")/../.."
COUNTS=${COUNTS:-"50 100 150 250"}
PRESETS=${PRESETS:-"a a_tree b c c_only off"}
FRAMES=${FRAMES:-600}
WARMUP=${WARMUP:-480}
EXTRA=${EXTRA:-}
OUT=${OUT:-"$HOME/.cache/rimeblood-agents/scratch/rimeblood-bench/cpu_$(date +%Y%m%d_%H%M%S).jsonl"}
mkdir -p "$(dirname "$OUT")"
: > "$OUT"
for c in $COUNTS; do
	for p in $PRESETS; do
		line=$(timeout 600 godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/bench/bench.tscn \
			-- count="$c" preset="$p" frames="$FRAMES" warmup="$WARMUP" $EXTRA 2>&1 | grep '^BENCH_JSON ' | head -1)
		if [ -z "$line" ]; then
			echo "FAIL count=$c preset=$p: no result" >&2
			continue
		fi
		echo "${line#BENCH_JSON }" >> "$OUT"
		echo "done count=$c preset=$p" >&2
	done
done
python3 -I "$(pwd)/tools/bench/summarize_cpu.py" "$OUT"
echo "raw results: $OUT" >&2
