#!/usr/bin/env bash
# M1b: does loot change the crowd's frame cost? The M1a rows (ring, dense, summoner at 150, preset b) with and
# without drops (every kill rolls §6's table; drops land with labels, beams and, on a real audio driver,
# sounds; at most 150 lie on the ground). Rows run RUNS times (default 2), interleaved. Headless and silent.
#   tools/bench/run_m1b_bench.sh
set -uo pipefail
cd "$(dirname "$0")/../.."
RUNS=${RUNS:-2}
FRAMES=${FRAMES:-600}
WARMUP=${WARMUP:-480}
OUT=${OUT:-"$HOME/.cache/openclaw/project-scratch/rimeblood-bench/m1b_$(date +%Y%m%d_%H%M%S).jsonl"}
mkdir -p "$(dirname "$OUT")"
: > "$OUT"
ROWS=(
	"scenario=ring count=150 preset=b enemy=hollowed drops=0"
	"scenario=ring count=150 preset=b enemy=hollowed drops=1"
	"scenario=dense count=150 preset=b enemy=hollowed drops=0"
	"scenario=dense count=150 preset=b enemy=hollowed drops=1"
	"scenario=dense count=150 preset=b enemy=hollowed hp=960 drops=0"
	"scenario=dense count=150 preset=b enemy=hollowed hp=960 drops=1"
	"scenario=summoner count=150 preset=b enemy=hollowed drops=0"
	"scenario=summoner count=150 preset=b enemy=hollowed drops=1"
)
for run in $(seq "$RUNS"); do
	for row in "${ROWS[@]}"; do
		line=$(timeout 600 godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/bench/bench.tscn \
			-- $row frames="$FRAMES" warmup="$WARMUP" 2>&1 | grep '^BENCH_JSON ' | head -1)
		if [ -z "$line" ]; then
			echo "FAIL $row: no result" >&2
			continue
		fi
		echo "${line#BENCH_JSON }" >> "$OUT"
		echo "done run $run: $row" >&2
	done
done
python3 -I "$(pwd)/tools/bench/summarize_m1b.py" "$OUT"
echo "raw results: $OUT" >&2
