#!/usr/bin/env bash
# The M1a CPU bench rows (docs/M1A_RESULTS.md): M0's scenario with the M1a code, the dense fight, the
# summoner (16 Thralls + 40 corpses), and two controls (a realistic kill rate, no enemy collision).
# Every row runs RUNS times (default 2), interleaved; one markdown table on stdout. About 3 minutes.
#   tools/bench/run_m1a_bench.sh
#   RUNS=3 FRAMES=900 tools/bench/run_m1a_bench.sh
set -uo pipefail
cd "$(dirname "$0")/../.."
RUNS=${RUNS:-2}
FRAMES=${FRAMES:-600}
WARMUP=${WARMUP:-480}
OUT=${OUT:-"$HOME/.cache/openclaw/project-scratch/rimeblood-bench/m1a_$(date +%Y%m%d_%H%M%S).jsonl"}
mkdir -p "$(dirname "$OUT")"
: > "$OUT"
ROWS=(
	"scenario=ring count=150 preset=a enemy=skeleton_minion"
	"scenario=ring count=150 preset=b enemy=skeleton_minion"
	"scenario=ring count=150 preset=c enemy=skeleton_minion"
	"scenario=ring count=150 preset=b enemy=hollowed"
	"scenario=dense count=150 preset=a enemy=hollowed"
	"scenario=dense count=150 preset=b enemy=hollowed"
	"scenario=dense count=150 preset=c enemy=hollowed"
	"scenario=dense count=150 preset=b enemy=hollowed hp=960"
	"scenario=dense count=150 preset=b enemy=hollowed collide=0"
	"scenario=dense count=250 preset=b enemy=hollowed"
	"scenario=summoner count=150 preset=a enemy=hollowed"
	"scenario=summoner count=150 preset=b enemy=hollowed"
	"scenario=summoner count=100 preset=b enemy=hollowed"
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
python3 -I "$(pwd)/tools/bench/summarize_m1a.py" "$OUT"
echo "raw results: $OUT" >&2
