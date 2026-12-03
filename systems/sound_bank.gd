class_name SoundBank
extends RefCounted
## Every sound in the game is a named slot (docs/SOUNDS.md lists each one: when it plays, its files, its
## volume). A slot plays, in this order of preference:
##   1. a file named for the slot in res://assets/sounds/ (`<slot>.ogg` or `<slot>.wav`): drop one in and run
##      tools/play.sh (it imports), no code change;
##   2. the slot's recorded files from SLOTS (several takes: one is picked at random per play);
##   3. the slot's code-made stand-in (tools/gen_sounds.py).
## Volume, base pitch and per-play pitch variation are in SLOTS and apply to whichever file plays. Third-party
## files need a row in assets/CREDITS.md and their pack's licence beside them (the tests check the rows).

const SOUND_DIR := "res://assets/sounds/"
const EXTENSIONS := ["ogg", "wav"]

## slot -> {files: recorded takes (under assets/sounds/), stand_in: code-made file, volume_db, pitch (base),
## pitch_var (± share per play), peak_db: the loudest take's peak in dBFS, measured with ffmpeg volumedetect for
## recorded files (the tests measure the stand-ins). Loudness rule: peak_db + volume_db stays at least 3 dB under
## the Rare drop's peak (-3.1 dB), so a Rare still stands out in a fight.}
const SLOTS := {
	# --- Drops (the loot filter picks the slot). Unchanged since M1b: the owner can tell a Rare by ear. ---
	"drop_plain": {"stand_in": "drop_plain.wav", "volume_db": 0.0, "peak_db": -9.1},
	"drop_socketed": {"stand_in": "drop_socketed.wav", "volume_db": 0.0, "peak_db": -6.9},
	"drop_magic": {"stand_in": "drop_magic.wav", "volume_db": 0.0, "peak_db": -6.0},
	"drop_rare": {"stand_in": "drop_rare.wav", "volume_db": 0.0, "peak_db": -3.1},
	"drop_unique": {"stand_in": "drop_unique.wav", "volume_db": 0.0, "peak_db": -2.5},
	"drop_cinder": {"stand_in": "drop_cinder.wav", "volume_db": 0.0, "peak_db": -5.2},
	"drop_gem": {"stand_in": "drop_gem.wav", "volume_db": 0.0, "peak_db": -6.9},
	"drop_gold": {"stand_in": "drop_gold.wav", "volume_db": 0.0, "peak_db": -8.0},
	"drop_potion": {"stand_in": "drop_potion.wav", "volume_db": 0.0, "peak_db": -8.0},
	"drop_frozen": {"stand_in": "drop_frozen.wav", "volume_db": 0.0, "peak_db": -5.2},
	# --- Leech Bolt ---
	"bolt_cast": {"stand_in": "sfx_bolt_cast.wav", "volume_db": -4.0, "pitch_var": 0.08, "peak_db": -9.9},
	"bolt_hit": {"files": ["kenney_impact/impactSoft_medium_000.ogg", "kenney_impact/impactSoft_medium_001.ogg",
		"kenney_impact/impactSoft_medium_002.ogg", "kenney_impact/impactSoft_medium_003.ogg", "kenney_impact/impactSoft_medium_004.ogg"],
		"volume_db": -10.0, "pitch_var": 0.06, "peak_db": -0.9},
	"bolt_kill": {"files": ["kenney_impact/impactSoft_heavy_000.ogg", "kenney_impact/impactSoft_heavy_001.ogg",
		"kenney_impact/impactSoft_heavy_002.ogg", "kenney_impact/impactSoft_heavy_003.ogg", "kenney_impact/impactSoft_heavy_004.ogg"],
		"volume_db": -5.5, "pitch_var": 0.05, "peak_db": -0.9},
	"wisp": {"stand_in": "sfx_wisp.wav", "volume_db": -8.0, "pitch_var": 0.1, "peak_db": -14.0},
	# --- The rest of the M1a kit ---
	"basic_swing": {"files": ["kenney_rpg/drawKnife1.ogg", "kenney_rpg/drawKnife2.ogg", "kenney_rpg/drawKnife3.ogg"],
		"volume_db": 5.0, "pitch_var": 0.06, "peak_db": -11.4},
	"basic_hit": {"files": ["kenney_rpg/knifeSlice.ogg", "kenney_rpg/knifeSlice2.ogg"], "volume_db": -7.0, "pitch_var": 0.06, "peak_db": 0.0},
	"shards_cast": {"stand_in": "sfx_shards_cast.wav", "volume_db": -5.0, "pitch_var": 0.08, "peak_db": -10.5},
	"shards_hit": {"files": ["kenney_impact/impactGlass_light_000.ogg", "kenney_impact/impactGlass_light_001.ogg",
		"kenney_impact/impactGlass_light_002.ogg", "kenney_impact/impactGlass_light_003.ogg", "kenney_impact/impactGlass_light_004.ogg"],
		"volume_db": -7.0, "pitch_var": 0.1, "peak_db": -0.8},
	"raise_thrall": {"stand_in": "sfx_raise_thrall.wav", "volume_db": -4.0, "pitch_var": 0.05, "peak_db": -8.9},
	"red_mist": {"stand_in": "sfx_red_mist.wav", "volume_db": -4.0, "pitch_var": 0.06, "peak_db": -9.4},
	# --- M2: Open Vein (a pulse about twice a second while the beam holds) and the square's ambience (loops) ---
	"open_vein": {"stand_in": "sfx_open_vein.wav", "volume_db": -5.0, "pitch_var": 0.07, "peak_db": -10.5},
	# --- M4b: the rest of the first-playable ten (stand-ins reuse M1b's files until the owner picks; docs/SOUNDS.md) ---
	"heartburst": {"files": ["kenney_impact/impactSoft_heavy_000.ogg", "kenney_impact/impactSoft_heavy_002.ogg"], "volume_db": -6.0, "pitch": 0.7, "pitch_var": 0.05, "peak_db": -0.9},
	"clot_shell": {"stand_in": "sfx_shards_cast.wav", "volume_db": -4.0, "pitch": 0.75, "pitch_var": 0.05, "peak_db": -10.5},
	"spine_wall": {"files": ["kenney_impact/impactGlass_light_001.ogg", "kenney_impact/impactGlass_light_003.ogg"], "volume_db": -6.0, "pitch": 0.6, "pitch_var": 0.06, "peak_db": -0.8},
	"red_thaw": {"files": ["kenney_impact/impactSoft_heavy_001.ogg", "kenney_impact/impactSoft_heavy_003.ogg"], "volume_db": -6.0, "pitch": 0.85, "pitch_var": 0.06, "peak_db": -0.9},
	"raise_wailer": {"stand_in": "sfx_raise_thrall.wav", "volume_db": -4.0, "pitch": 1.25, "pitch_var": 0.05, "peak_db": -8.9},
	# Red Slush and Gorge (Act 1's last two skills): stand-ins from the same files until the owner picks.
	"red_slush": {"files": ["kenney_impact/impactSoft_heavy_000.ogg", "kenney_impact/impactSoft_heavy_002.ogg"], "volume_db": -7.0, "pitch": 0.55, "pitch_var": 0.06, "peak_db": -0.9},
	"gorge": {"files": ["kenney_impact/impactSoft_heavy_001.ogg", "kenney_impact/impactSoft_heavy_003.ogg"], "volume_db": -8.0, "pitch": 1.2, "pitch_var": 0.08, "peak_db": -0.9},
	# --- M4b: the Sledge-Hound and Frostgate Mill ---
	"hound_bite": {"files": ["kenney_impact/impactPunch_heavy_000.ogg", "kenney_impact/impactPunch_heavy_002.ogg"], "volume_db": -6.0, "pitch": 0.7, "pitch_var": 0.05, "peak_db": -0.9},
	"hound_lash": {"files": ["kenney_rpg/metalLatch.ogg"], "volume_db": -7.0, "pitch": 0.6, "pitch_var": 0.05, "peak_db": 0.0},
	"hound_drag": {"files": ["kenney_rpg/dropLeather.ogg"], "volume_db": -8.0, "pitch": 0.55, "pitch_var": 0.05, "peak_db": -0.1},
	"hound_snap": {"files": ["kenney_rpg/metalPot1.ogg", "kenney_rpg/metalPot2.ogg"], "volume_db": -8.0, "pitch": 0.7, "peak_db": 0.0},
	"hound_howl": {"stand_in": "sfx_amb_wind.wav", "volume_db": 0.0, "pitch": 1.6, "peak_db": -13.2},
	"hound_pounce": {"files": ["kenney_impact/impactPunch_heavy_001.ogg", "kenney_impact/impactPunch_heavy_003.ogg"], "volume_db": -6.0, "pitch": 0.6, "pitch_var": 0.05, "peak_db": -0.9},
	"skarrow_swipe": {"files": ["kenney_impact/impactPunch_heavy_000.ogg", "kenney_impact/impactPunch_heavy_002.ogg"], "volume_db": -6.0, "pitch": 0.55, "pitch_var": 0.05, "peak_db": -0.9},
	"skarrow_slam": {"files": ["kenney_impact/impactPunch_heavy_001.ogg", "kenney_impact/impactPunch_heavy_003.ogg"], "volume_db": -6.0, "pitch": 0.45, "pitch_var": 0.05, "peak_db": -0.9},
	"skarrow_ice": {"files": ["kenney_rpg/metalPot1.ogg", "kenney_rpg/metalPot2.ogg"], "volume_db": -8.0, "pitch": 1.3, "pitch_var": 0.08, "peak_db": 0.0},
	"skarrow_roar": {"stand_in": "sfx_amb_wind.wav", "volume_db": 0.0, "pitch": 0.9, "peak_db": -13.2},
	"skarrow_feast": {"files": ["kenney_rpg/dropLeather.ogg"], "volume_db": -8.0, "pitch": 0.7, "pitch_var": 0.1, "peak_db": -0.1},
	"skarrow_grab": {"files": ["kenney_rpg/clothBelt.ogg"], "volume_db": -6.0, "pitch": 0.6, "pitch_var": 0.04, "peak_db": -4.3},
	"corpse_burn": {"stand_in": "sfx_amb_wind.wav", "volume_db": 0.0, "pitch": 2.2, "peak_db": -13.2},
	"boss_tell": {"files": ["kenney_rpg/clothBelt.ogg"], "volume_db": -6.0, "pitch": 0.5, "pitch_var": 0.04, "peak_db": -4.3},
	"fire_relit": {"stand_in": "sfx_amb_fire.wav", "volume_db": 0.0, "pitch": 1.2, "peak_db": -12.0},
	"amb_fire": {"stand_in": "sfx_amb_fire.wav", "volume_db": -2.0, "loop": true, "peak_db": -12.0},
	"amb_wind": {"stand_in": "sfx_amb_wind.wav", "volume_db": -4.0, "loop": true, "peak_db": -13.2},
	"dodge": {"files": ["kenney_rpg/cloth1.ogg", "kenney_rpg/cloth2.ogg", "kenney_rpg/cloth3.ogg", "kenney_rpg/cloth4.ogg"],
		"volume_db": -3.0, "pitch_var": 0.06, "peak_db": -3.5},
	"enemy_death": {"files": ["kenney_rpg/dropLeather.ogg"], "volume_db": -8.0, "pitch": 0.85, "pitch_var": 0.06, "peak_db": -0.1},
	"hero_hit": {"files": ["kenney_impact/impactPunch_heavy_000.ogg", "kenney_impact/impactPunch_heavy_001.ogg",
		"kenney_impact/impactPunch_heavy_002.ogg", "kenney_impact/impactPunch_heavy_003.ogg", "kenney_impact/impactPunch_heavy_004.ogg"],
		"volume_db": -6.0, "pitch_var": 0.05, "peak_db": -0.9},
	"footstep": {"files": ["kenney_impact/footstep_snow_000.ogg", "kenney_impact/footstep_snow_001.ogg", "kenney_impact/footstep_snow_002.ogg",
		"kenney_impact/footstep_snow_003.ogg", "kenney_impact/footstep_snow_004.ogg"], "volume_db": -11.0, "pitch_var": 0.08, "peak_db": -0.9},
	# --- Inventory and menus (not part of the F9 feel switch) ---
	"ui_gold": {"files": ["kenney_rpg/handleCoins.ogg", "kenney_rpg/handleCoins2.ogg"], "volume_db": -7.0, "pitch_var": 0.05, "peak_db": 0.0},
	"ui_pickup": {"files": ["kenney_rpg/handleSmallLeather.ogg", "kenney_rpg/handleSmallLeather2.ogg"], "volume_db": 4.0, "pitch_var": 0.06, "peak_db": -11.6},
	"ui_place": {"files": ["kenney_rpg/dropLeather.ogg"], "volume_db": -10.0, "pitch_var": 0.06, "peak_db": -0.1},
	"ui_equip": {"files": ["kenney_rpg/clothBelt.ogg", "kenney_rpg/clothBelt2.ogg"], "volume_db": -2.0, "pitch_var": 0.05, "peak_db": -4.3},
	"ui_socket": {"files": ["kenney_rpg/metalLatch.ogg"], "volume_db": -8.0, "pitch_var": 0.05, "peak_db": 0.0},
	"ui_stoke": {"files": ["kenney_rpg/metalPot1.ogg", "kenney_rpg/metalPot2.ogg", "kenney_rpg/metalPot3.ogg"], "volume_db": -14.0, "pitch_var": 0.04, "peak_db": 0.0},
	"ui_chest_open": {"files": ["kenney_rpg/doorOpen_1.ogg", "kenney_rpg/doorOpen_2.ogg"], "volume_db": -8.0, "pitch_var": 0.04, "peak_db": 0.0},
	"ui_chest_close": {"files": ["kenney_rpg/doorClose_1.ogg", "kenney_rpg/doorClose_2.ogg", "kenney_rpg/doorClose_3.ogg", "kenney_rpg/doorClose_4.ogg"], "volume_db": -12.0, "pitch_var": 0.04, "peak_db": 0.0},
	"ui_open": {"files": ["kenney_interface/open_001.ogg", "kenney_interface/open_002.ogg", "kenney_interface/open_003.ogg", "kenney_interface/open_004.ogg"], "volume_db": -12.0, "peak_db": -0.9},
	"ui_close": {"files": ["kenney_interface/close_001.ogg", "kenney_interface/close_002.ogg", "kenney_interface/close_003.ogg", "kenney_interface/close_004.ogg"], "volume_db": -12.0, "peak_db": -0.9},
	"ui_tab": {"files": ["kenney_interface/switch_002.ogg", "kenney_interface/switch_004.ogg", "kenney_interface/switch_005.ogg"], "volume_db": -6.0, "peak_db": -0.9},
	"ui_select": {"files": ["kenney_interface/select_001.ogg", "kenney_interface/select_002.ogg", "kenney_interface/select_007.ogg", "kenney_interface/select_008.ogg"], "volume_db": -12.0, "peak_db": -1.0},
	# The town portal (owner 2026-11-30): placeholders until it gets its own sounds (stand-ins pitched up, quiet).
	"portal_open": {"stand_in": "sfx_amb_wind.wav", "volume_db": -6.0, "pitch": 1.8, "peak_db": -13.2},
	"portal_travel": {"stand_in": "sfx_amb_wind.wav", "volume_db": -6.0, "pitch": 1.4, "peak_db": -13.2},
	"portal_close": {"stand_in": "sfx_amb_wind.wav", "volume_db": -8.0, "pitch": 1.1, "peak_db": -13.2},
	"ui_error": {"files": ["kenney_interface/error_004.ogg", "kenney_interface/error_008.ogg"], "volume_db": -9.0, "peak_db": -1.0},
}
const RARE_PEAK_DB := -3.1

## Tests point this at a user:// folder to prove a file named for a slot wins.
static var override_dir := SOUND_DIR
static var _cache := {}        ## slot -> Array[AudioStream] (the takes)
static var _source := {}       ## slot -> Array[String] (their paths)

static func info(slot: String) -> Dictionary:
	return SLOTS.get(slot, {})

static func volume_db(slot: String) -> float:
	return float(info(slot).get("volume_db", 0.0))

static func pitch(slot: String) -> float:
	return float(info(slot).get("pitch", 1.0))

static func pitch_var(slot: String) -> float:
	return float(info(slot).get("pitch_var", 0.0))

## The paths a slot names in the table (recorded takes, or its stand-in).
static func table_paths(slot: String) -> Array[String]:
	var out: Array[String] = []
	var d := info(slot)
	for f: String in d.get("files", []):
		out.append(SOUND_DIR.path_join(f))
	if out.is_empty() and d.has("stand_in"):
		out.append(SOUND_DIR.path_join(str(d.stand_in)))
	return out

static func _takes(slot: String) -> Array:
	if _cache.has(slot):
		return _cache[slot]
	var streams := []
	var paths: Array[String] = []
	for ext: String in EXTENSIONS:
		var path := override_dir.path_join("%s.%s" % [slot, ext])
		var s := _load(path, ext)
		if s:
			streams.append(s)
			paths.append(path)
			break
	if streams.is_empty():
		for path in table_paths(slot):
			var s := _load(path, path.get_extension())
			if s:
				streams.append(s)
				paths.append(path)
	_cache[slot] = streams
	_source[slot] = paths
	return streams

## One take for a slot (random among several), or null.
static func stream(slot: String) -> AudioStream:
	var t := _takes(slot)
	return t[randi() % t.size()] if t.size() > 0 else null

## Every take a slot will pick from.
static func takes(slot: String) -> Array:
	return _takes(slot)

## Where a slot's sound comes from (the first path; "" if none). Tests read it.
static func source(slot: String) -> String:
	_takes(slot)
	var p: Array = _source.get(slot, [])
	return str(p[0]) if p.size() > 0 else ""

static func _load(path: String, ext: String) -> AudioStream:
	# An imported file (in the project; tools/play.sh imports first), else a raw file read at run time.
	if path.begins_with("res://") and ResourceLoader.exists(path):
		return load(path) as AudioStream
	if not FileAccess.file_exists(path):
		return null
	match ext:
		"wav": return AudioStreamWAV.load_from_file(path)
		"ogg": return AudioStreamOggVorbis.load_from_file(path)
	return null

static func clear_cache() -> void:
	_cache.clear()
	_source.clear()

## Sets up a player for one play of a slot (a random take, its volume and pitch). False if it has no sound.
static func prepare(p: AudioStreamPlayer, slot: String) -> bool:
	var s := stream(slot)
	if s == null:
		return false
	p.stream = s
	p.volume_db = volume_db(slot)
	var v := pitch_var(slot)
	p.pitch_scale = pitch(slot) * (1.0 + (randf_range(-v, v) if v > 0.0 else 0.0))
	return true

## A looping copy of a slot's sound (M2's ambience), whatever kind of file it is; null if the slot has none.
static func loop_stream(slot: String) -> AudioStream:
	var s := stream(slot)
	if s == null:
		return null
	var c: AudioStream = s.duplicate()
	if c is AudioStreamWAV:
		var w := c as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = int(w.get_length() * w.mix_rate)
	elif c is AudioStreamOggVorbis:
		(c as AudioStreamOggVorbis).loop = true
	elif c is AudioStreamMP3:
		(c as AudioStreamMP3).loop = true
	return c
