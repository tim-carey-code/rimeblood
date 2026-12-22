#!/usr/bin/env bash
# The hero's 8 and Skarrow's 11 animations come from Adobe Mixamo, whose terms let a game use them but not
# redistribute the files, so this repository carries none of them (assets/art/mixamo.json). Without them the game
# plays CC0 stand-ins of the same lengths (MixamoClips): every rule and timing is the same, some moves just look
# plainer. This puts your own Mixamo downloads in:
#   tools/setup_mixamo.sh --list         # what to download from mixamo.com, and where to save it
#   tools/setup_mixamo.sh                # check the downloads, build assets/local/mixamo/*.glb (Blender), import
#   tools/setup_mixamo.sh --from-git REV # the owner's private archive only: take the whole models from a commit made
#                                        # before the split (2026-12-09), no Blender or downloads needed
# assets/local/ is git-ignored: never commit it. Blender 5.3 must be on PATH for the default mode; Godot for the import.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}   # set GODOT=/path/to/godot to import with another engine build

clips() {   # clips <art config>: prints "dir<TAB>file" for each Mixamo clip of tools/art/<config>
	python3 -I - "tools/art/$1" <<'EOF'
import json, os, sys
cfg = json.load(open(sys.argv[1]))
for c in cfg["mixamo_clips"]:
    print("%s\t%s" % (os.path.expanduser(cfg["mixamo_dir"]), c["file"]))
EOF
}

show_list() {
	cat <<'EOF'
Download each clip from https://www.mixamo.com (sign in with a free Adobe ID):
  1. Character: Y Bot (Mixamo's default).
  2. Search the clip's name (the file name without .fbx) and pick it.
  3. Download: Format "FBX Binary(.fbx)", Skin "Without Skin", Frames per Second 30, Keyframe Reduction "none".
     "In Place" doesn't matter: the pipeline keeps the hips over the feet.
  4. Save it under exactly the name below, in the folder shown (or set RIMEBLOOD_MIXAMO / RIMEBLOOD_MIXAMO_SKARROW).
EOF
	local missing=0
	for cfg in hero.json skarrow.json; do
		local env=RIMEBLOOD_MIXAMO
		[ "$cfg" = skarrow.json ] && env=RIMEBLOOD_MIXAMO_SKARROW
		echo
		echo "${cfg%.json}:"
		while IFS=$'\t' read -r dir file; do
			dir=${!env:-$dir}
			if [ -f "$dir/$file" ]; then
				echo "  ok       $dir/$file"
			else
				echo "  MISSING  $dir/$file"
				missing=$((missing + 1))
			fi
		done < <(clips "$cfg")
	done
	return "$missing"
}

need_godot() {   # checked before anything is built, so a wrong GODOT= can't end in a false "Imported"
	command -v "$GODOT" >/dev/null || { echo "Godot not found (expected '$GODOT'; set GODOT=/path/to/godot)." >&2; exit 1; }
}

do_import() {
	"$GODOT" --headless --audio-driver Dummy --path . --import >/dev/null 2>&1 || true
	echo "Imported. The game now plays your own Mixamo clips (tools/run_tests.sh mixamo checks them)."
}

case "${1:-}" in
	--list)
		show_list || true
		;;
	--from-git)
		rev=${2:?usage: tools/setup_mixamo.sh --from-git REV (a commit before the Mixamo split)}
		need_godot
		mkdir -p assets/local/mixamo
		for f in hero/leechwright skarrow/skarrow; do
			git show "$rev:assets/art/$f.glb" > "assets/local/mixamo/.tmp.glb"
			mv assets/local/mixamo/.tmp.glb "assets/local/mixamo/$(basename $f).glb"
		done
		echo "Took the whole hero and Skarrow from $rev into assets/local/mixamo/."
		do_import
		;;
	"")
		need_godot
		if ! show_list; then
			echo
			echo "Download the clips marked MISSING, then run this again."
			exit 1
		fi
		command -v blender >/dev/null || { echo "Blender 5.3 is not on PATH (it builds the clips onto the models)."; exit 1; }
		for m in hero skarrow; do
			log=$(mktemp "${XDG_CACHE_HOME:-$HOME/.cache}/rimeblood-mixamo.XXXXXX")
			if ! blender -b --factory-startup --python "$PWD/tools/art/build_mixamo_local.py" -- "$m" >"$log" 2>&1 \
				|| ! grep -q "^pipeline: done" "$log"; then
				grep -E "Error|Traceback|pipeline" "$log" | tail -20
				echo "building the $m clips FAILED (log: $log)"
				exit 1
			fi
			grep "^pipeline: wrote" "$log"
			rm -f "$log"
		done
		do_import
		;;
	*)
		sed -n 2,11p "$0"
		exit 1
		;;
esac
