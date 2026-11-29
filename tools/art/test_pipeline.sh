#!/usr/bin/env bash
# The pipeline script test (GAME_PLAN M3, "Tests: a pipeline script test"): runs the art pipeline on its inputs into
# a scratch folder and checks the rebuild reproduces the committed outputs: the same bone names (sockets included),
# meshes and material slots, clip names and lengths, and icons at the same sizes. Needs Blender and the sources
# (tools/art/README.md); the game's own tests (tools/run_tests.sh) never do.
#   tools/art/test_pipeline.sh
set -uo pipefail
cd "$(dirname "$0")/../.."
scratch=${XDG_CACHE_HOME:-$HOME/.cache}/openclaw/project-scratch
mkdir -p "$scratch"
out=$(mktemp -d "$scratch/rimeblood-art-test.XXXXXX")
trap 'rm -rf "$out"' EXIT
tools/art/build.sh "$out" || { echo "FAIL the pipeline ran"; exit 1; }
echo "PASS the pipeline ran"
python3 tools/art/compare_manifest.py "$out" assets/art
