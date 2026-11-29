#!/usr/bin/env bash
# The art pipeline in one command (M3): headless Blender 5.3 regenerates the hero, the gear, the Sledge-Hound and the
# item icons from the CC0 sources, and writes assets/art/manifest.json. The game and the tests never need Blender:
# the outputs are committed. Sources come from RIMEBLOOD_DOWNLOADS (default ~/.local/share/openclaw/rimeblood/downloads;
# see tools/art/README.md). Usage:
#   tools/art/build.sh                 # regenerate assets/art/ in place (then import: godot --headless --path . --import)
#   tools/art/build.sh <out_dir>       # write somewhere else (the pipeline test does this)
set -euo pipefail
cd "$(dirname "$0")/../.."
out=${1:-$PWD/assets/art}
mkdir -p "$out"
log=$(mktemp "${XDG_CACHE_HOME:-$HOME/.cache}/rimeblood-art.XXXXXX")
trap 'rm -f "$log"' EXIT
if ! blender -b --factory-startup --python "$PWD/tools/art/build.py" -- "$(cd "$out" && pwd)" >"$log" 2>&1 \
	|| ! grep -q "^pipeline: done" "$log"; then
	grep -E "Error|Traceback|File \"|line [0-9]|pipeline" "$log" | tail -30
	echo "art pipeline FAILED (full log above was $log)"
	exit 1
fi
grep "^pipeline:" "$log"
