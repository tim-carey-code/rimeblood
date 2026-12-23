#!/usr/bin/env bash
# The owner's one-command launch: imports assets (needed once after a checkout), then starts the game in a
# window. Agents never run this: it opens a window on the owner's desktop.
#   tools/play.sh                  # the game: the Overworld with your main save (the main scene; F5 in the editor is the same)
#   tools/play.sh square           # M2's look test: Saltwick's fire square at night (your hero, read-only)
#   tools/play.sh gear             # M3: the square with a fresh, unsaved hero and the M3 gear in his backpack
#   tools/play.sh hound            # M3: the Sledge-Hound clip viewer (keys 1-8, d-pad or arrows, A / Enter replays)
#   tools/play.sh road             # M4a: the road out (Saltwick Hold, Drift Road, Blackpine Wood) in its own save slot
#                                  #   (user://saves/m4a/; your M1-M3 hero is not touched). `tools/play.sh road -- fresh`
#                                  #   starts that slot over with a new hero.
#   tools/play.sh quests           # M4f: Act 1's quests from a new hero in Saltwick, in its own save slot (user://saves/m4f/);
#                                  #   `tools/play.sh quests -- fresh` starts that slot over.
#   tools/play.sh world            # M4a with your main save (migrated to the new format: it wakes in Saltwick Hold)
#   tools/play.sh mill             # M4b: the whole road to Frostgate Mill and the Sledge-Hound in its own save slot
#                                  #   (user://saves/m4b/; your other heroes are not touched). `tools/play.sh mill -- fresh`
#                                  #   starts that slot over with a new hero.
#   tools/play.sh hound_fight      # M4b: practise the Sledge-Hound: a new level 8 hero (7 skill points to place: C / K),
#                                  #   at the foot of the mill's climb with only the hound there; never saved
#   tools/play.sh barrows          # M4c: the Thaw Barrows and Skarrow in their own save slot (user://saves/m4c/): the first
#                                  #   start is a level 8 hero by the mill's fire, the hound slain (the Barrow Door is behind
#                                  #   the fire); then he loads. `tools/play.sh barrows -- fresh` starts that slot over.
#   tools/play.sh skarrow_fight    # M4c: practise Skarrow: a geared level 10 Drain hero with skills already slotted at the
#                                  #   Gnawing Hall's door; he wakes there after a death; never saved
#   tools/play.sh slush_gorge      # Red Slush and Gorge (Act 1's last two skills): a new level 9 hero at the top of Barrows
#                                  #   floor 1 with them placed and slotted (X Leech Bolt, Y Raise Thrall, RB Red Slush,
#                                  #   LT Gorge, RT Red Thaw; keys 1-4); never saved
#   tools/play.sh ice_mine         # C1: the Ice Mine: a geared level 12 hero at the top of floor 1 (Splitmaul halfway down;
#                                  #   the stair down to the Red Seam's floor, Mother Seamfast and the chest); every Act 1
#                                  #   waypoint found, the mine's floor 2 too; never saved
#   tools/play.sh whiteout         # M4d: a new level 6 hero at Blackpine Wood's waypoint with the Whiteout just begun (20
#                                  #   minutes of storm, then 10 clear); never saved. QA: `tools/play.sh whiteout -- whiteout_left=60
#                                  #   whiteout_speed=10` ends the storm in a minute, then runs the clock 10x. Any slot also
#                                  #   takes `-- whiteout=on|off whiteout_left=S whiteout_speed=N`.
#   tools/play.sh ui               # UI overhaul: a new level 11 hero in Saltwick Hold between the stash and Brannoc, with
#                                  #   stat and skill points unspent, 5000 gold and a kit for every menu pad check (S1-S7: the
#                                  #   Balefire lancet, Magic and Rare rings, the staff with a vessel worn, Banked Fire, a Worn
#                                  #   knife, a unique, 3 Smoor, Tinder, a Frozen block); never saved (docs/PLAYTEST.md)
#   tools/play.sh autoequip        # auto-equip on pickup: a new level 2 hero in Saltwick Hold with only the starting lancet
#                                  #   and gear on the ground; what fits an empty slot goes straight on (Options > Gameplay >
#                                  #   Auto-equip pickups turns it off); never saved
#   tools/play.sh creature         # C0: the M1 strip with the Hollowed in Tim's Meshy body (hollow_rigged.glb, cleaned to
#                                  #   6,000 triangles, Meshy's own rig and clips); never saved. Any start takes the same swap:
#                                  #   `tools/play.sh road -- swap=hollowed:hollowed_meshy` (docs/C0_RESULTS.md)
#   tools/play.sh timed            # the timed run for the XP curve: the whole road in its own save slot (user://saves/timed/;
#                                  #   no other hero is touched). `tools/play.sh timed -- fresh` starts that slot over. The play
#                                  #   clock's log is written beside it (character_play_log.txt)
#   tools/play.sh falls_road       # C1: the Falls Road (levels 11-12): a new level 11 hero just after Skarrow, by Frostgate
#                                  #   Mill's fire with the Mill Head gate (behind the fire, left of the Barrow Door) open;
#                                  #   its waypoint is at the Cutters' Yard halfway; never saved
# GODOT=/path/to/godot picks the engine build (default: `godot` on PATH), e.g. GODOT=~/.local/opt/godot-4.7.2/... .
# Extra arguments go to Godot, e.g. `tools/play.sh -- save=off` to play without touching your save.
# Test flags (debug builds only; nothing is ever written: god / nomobs load the slot's hero read-only, unlock starts fresh):
#   god      no life lost to hits, no Warmth spent, no death       nomobs   no packs, bosses, events or Whiteout elites
#   unlock   a new level 30 hero in Rare gear, every waypoint found, every quest and boss done (every gate and door open)
# after `--`, e.g. `tools/play.sh road -- god nomobs unlock`. In play, F11 flips god and F12 flips nomobs.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
command -v "$GODOT" >/dev/null || { echo "Godot not found (expected '$GODOT'; set GODOT=/path/to/godot)." >&2; exit 1; }
scene=()
case "${1:-}" in
	square) scene=(res://scenes/main/square.tscn); shift ;;
	gear) scene=(res://scenes/main/square.tscn); shift; set -- "$@" -- gear ;;
	hound) scene=(res://scenes/viewer/hound_viewer.tscn); shift ;;
	road) scene=(res://scenes/main/world.tscn); shift
		extra=(save_path=user://saves/m4a/character.json)
		if [ "${1:-}" = "--" ]; then shift; extra+=("$@"); fi
		set -- -- "${extra[@]}" ;;
	quests) scene=(res://scenes/main/world.tscn); shift
		extra=(save_path=user://saves/m4f/character.json)
		if [ "${1:-}" = "--" ]; then shift; extra+=("$@"); fi
		set -- -- "${extra[@]}" ;;
	world) scene=(res://scenes/main/world.tscn); shift ;;
	timed) scene=(res://scenes/main/world.tscn); shift
		extra=(save_path=user://saves/timed/character.json)
		if [ "${1:-}" = "--" ]; then shift; extra+=("$@"); fi
		set -- -- "${extra[@]}" ;;
	mill) scene=(res://scenes/main/world.tscn); shift
		extra=(save_path=user://saves/m4b/character.json)
		if [ "${1:-}" = "--" ]; then shift; extra+=("$@"); fi
		set -- -- "${extra[@]}" ;;
	barrows) scene=(res://scenes/main/world.tscn); shift
		extra=(save_path=user://saves/m4c/character.json barrows_start)
		if [ "${1:-}" = "--" ]; then shift; extra+=("$@"); fi
		set -- -- "${extra[@]}" ;;
	skarrow_fight) scene=(res://scenes/main/world.tscn); shift
		extra=(skarrow_fight save=off)
		if [ "${1:-}" = "--" ]; then shift; extra+=("$@"); fi
		set -- -- "${extra[@]}" ;;
	slush_gorge) scene=(res://scenes/main/world.tscn); shift
		extra=(slush_gorge save=off)
		if [ "${1:-}" = "--" ]; then shift; extra+=("$@"); fi
		set -- -- "${extra[@]}" ;;
	whiteout) scene=(res://scenes/main/world.tscn); shift
		extra=(whiteout save=off)
		if [ "${1:-}" = "--" ]; then shift; extra+=("$@"); fi
		set -- -- "${extra[@]}" ;;
	autoequip) scene=(res://scenes/main/world.tscn); shift
		extra=(auto_equip_check save=off)
		if [ "${1:-}" = "--" ]; then shift; extra+=("$@"); fi
		set -- -- "${extra[@]}" ;;
	ui) scene=(res://scenes/main/world.tscn); shift
		extra=(ui_check save=off)
		if [ "${1:-}" = "--" ]; then shift; extra+=("$@"); fi
		set -- -- "${extra[@]}" ;;
	ice_mine) scene=(res://scenes/main/world.tscn); shift
		extra=(ice_mine save=off)
		if [ "${1:-}" = "--" ]; then shift; extra+=("$@"); fi
		set -- -- "${extra[@]}" ;;
	falls_road) scene=(res://scenes/main/world.tscn); shift
		extra=(falls_road save=off)
		if [ "${1:-}" = "--" ]; then shift; extra+=("$@"); fi
		set -- -- "${extra[@]}" ;;
	hound_fight) scene=(res://scenes/main/world.tscn); shift
		extra=(hound_fight save=off)
		if [ "${1:-}" = "--" ]; then shift; extra+=("$@"); fi
		set -- -- "${extra[@]}" ;;
	creature) scene=(res://scenes/main/strip.tscn); shift
		extra=(swap=hollowed:hollowed_meshy save=off)
		if [ "${1:-}" = "--" ]; then shift; extra+=("$@"); fi
		set -- -- "${extra[@]}" ;;
esac
"$GODOT" --headless --path . --import >/dev/null 2>&1 || { echo "import failed: run '$GODOT --headless --path . --import' to see why"; exit 1; }
exec "$GODOT" --path . "${scene[@]}" "$@"
