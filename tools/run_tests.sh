#!/usr/bin/env bash
# Runs the import check and every test scene in tools/tests/, headless and silent (dummy audio), each with a
# timeout. A test fails on a non-zero exit code, any FAIL line, or any SCRIPT ERROR in its output (in the
# editor a script error freezes the game in the debugger even if every check passes).
#   tools/run_tests.sh                    # import check + all tests
#   tools/run_tests.sh movement enemies   # just these (test_movement, test_enemies), no import check
set -uo pipefail
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}   # set GODOT=/path/to/godot to run another engine build
command -v "$GODOT" >/dev/null || { echo "Godot not found (expected '$GODOT'; set GODOT=/path/to/godot)." >&2; exit 1; }
TIMEOUT=${TIMEOUT:-120}
BASE_TIMEOUT=$TIMEOUT
# A script that fails to parse leaves its test scene running forever; stop it as soon as Godot reports it.
outdir=$(mktemp -d "${XDG_CACHE_HOME:-$HOME/.cache}/rimeblood-tests.XXXXXX")
trap 'rm -rf "$outdir"' EXIT
run_godot() {   # run_godot <outfile> <godot args...>; sets rc (124 = timeout, 125 = parse error)
	local f=$1; shift
	"$GODOT" "$@" >"$f" 2>&1 &
	local pid=$! start=$SECONDS
	rc=
	while kill -0 "$pid" 2>/dev/null; do
		if grep -qE "Parse Error|Compile Error" "$f"; then
			sleep 0.3; kill "$pid" 2>/dev/null; wait "$pid" 2>/dev/null; rc=125; return
		fi
		if [ $((SECONDS - start)) -ge "$TIMEOUT" ]; then
			kill "$pid" 2>/dev/null; wait "$pid" 2>/dev/null; rc=124; return
		fi
		sleep 0.1
	done
	wait "$pid"; rc=$?
}
failed=0
total=0
ran=0
if [ $# -gt 0 ]; then
	scenes=()
	for n in "$@"; do scenes+=("tools/tests/test_$n.tscn"); done
else
	scenes=(tools/tests/test_*.tscn)
	# 1. The project imports clean: no errors, no script errors.
	out=$(timeout "$TIMEOUT" "$GODOT" --headless --audio-driver Dummy --path . --import 2>&1)
	rc=$?
	errs=$(grep -cE "^ERROR|SCRIPT ERROR" <<<"$out")
	ran=$((ran + 1))
	if [ "$rc" -ne 0 ] || [ "$errs" -ne 0 ]; then
		failed=$((failed + 1))
		echo "FAIL import (exit $rc, $errs errors)"
		grep -E "^ERROR|SCRIPT ERROR|^ +at: " <<<"$out" | head -20
	else
		total=$((total + 1))
		echo "ok   import (1 check)"
	fi
fi
for t in "${scenes[@]}"; do
	ran=$((ran + 1))
	# A test may ask for a longer timeout with a "## timeout: N" line in its script (the M4a road bot).
	TIMEOUT=$BASE_TIMEOUT
	own=$(grep -m1 -oE '^## timeout: [0-9]+' "${t%.tscn}.gd" 2>/dev/null | grep -oE '[0-9]+$')
	[ -n "$own" ] && [ "$own" -gt "$TIMEOUT" ] && TIMEOUT=$own
	run_godot "$outdir/out.txt" --headless --audio-driver Dummy --fixed-fps 60 --path . "res://$t"
	out=$(cat "$outdir/out.txt")
	script_errors=$(grep -c "SCRIPT ERROR" <<<"$out")
	fails=$(grep -c "^FAIL" <<<"$out")
	passes=$(grep -c "^PASS" <<<"$out")
	engine_errors=$(grep -c "^ERROR" <<<"$out")
	total=$((total + passes))
	if [ "$rc" -ne 0 ] || [ "$script_errors" -ne 0 ] || [ "$fails" -ne 0 ] || [ "$passes" -eq 0 ]; then
		failed=$((failed + 1))
		[ "$rc" -eq 124 ] && echo "TIMEOUT $t after ${TIMEOUT}s"
		[ "$rc" -eq 125 ] && echo "PARSE ERROR $t (stopped early)"
		echo "FAIL $t (exit $rc, $passes checks passed, $fails failed, $script_errors script errors)"
		grep -E "^FAIL|SCRIPT ERROR|Parse Error|^ +at: " <<<"$out" | head -20
	else
		note=""
		[ "$engine_errors" -ne 0 ] && note=", $engine_errors engine ERROR lines (look at them)"
		echo "ok   $t ($passes checks$note)"
	fi
done
echo "$total checks passed; $failed of $ran steps failed"
[ "$failed" -eq 0 ]
