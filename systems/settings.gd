extends Node
## The player's settings (owner 2026-12-03: "we need video options, audio, etc"): video, audio, interface, gameplay
## and controls, kept in `user://settings.cfg` (a ConfigFile, apart from the saves in user://saves/). Every value has a
## default in DEFAULTS; `set_value()` applies it at once and writes the file. The Options tab
## (`scripts/ui/options_view.gd`) is the screen; this is the store and the code that applies each value.
##
## Agent runs never touch the owner's file: a headless run (every test and tool), a scene under res://tools/ (captures,
## benches), or a run started with `-- save=off` or `-- settings=off` keeps the settings in memory only, from the defaults. Tests that need
## the file set `path` to a `user://test_*` path and call `load_file()`.
##
## Audio: the buses Music, SFX, Voice and Ambience (all into Master) are made here at start, so a player's `bus = "SFX"`
## finds them. Sounds pick their bus by kind: combat and menu sounds and drops SFX, the wind and fire Ambience, recorded
## NPC lines Voice, music Music.

signal changed(section: String, key: String)

const DEFAULT_PATH := "user://settings.cfg"
const BUSES: Array[String] = ["Music", "SFX", "Voice", "Ambience"]

## Window modes: "windowed", "borderless" (borderless full screen at the monitor's size), "fullscreen" (exclusive).
const WINDOW_MODES: Array[String] = ["windowed", "borderless", "fullscreen"]
const VSYNC_MODES: Array[String] = ["off", "on", "adaptive", "mailbox"]
const FPS_CAPS: Array[int] = [0, 30, 60, 90, 120, 144, 165, 240]           ## 0 = no cap
const BACKGROUND_FPS: Array[int] = [0, 10, 30, 60]                         ## 0 = same as in front
## Windowed sizes offered (those that fit the screen; the screen's own size is always offered too). 2560 x 1080 and
## 3440 x 1440 are the ultrawides.
const RESOLUTIONS: Array[String] = ["1280x720", "1366x768", "1600x900", "1920x1080", "2560x1080", "2560x1440", "3440x1440", "3840x1600", "3840x2160"]
const UPSCALERS: Array[String] = ["bilinear", "fsr1", "fsr2"]
const RENDER_SCALES: Array[float] = [0.5, 0.59, 0.67, 0.77, 0.85, 1.0]    ## FSR's performance, balanced and quality steps among them
const QUALITY: Array[String] = ["low", "medium", "high", "ultra", "custom"]
const SHADOWS: Array[String] = ["low", "medium", "high", "ultra"]
const AO: Array[String] = ["low", "medium", "high", "ultra"]
const AA: Array[String] = ["off", "fxaa", "smaa", "msaa2", "msaa4", "taa"]
const TEXT_SIZES: Array[float] = [1.0, 1.25, 1.5]
const BRIGHTNESS: Array[float] = [0.6, 0.7, 0.8, 0.9, 1.0, 1.1, 1.2, 1.3, 1.4, 1.5, 1.6]
const HUD_SCALES: Array[float] = [0.8, 0.9, 1.0, 1.1, 1.2, 1.3]
const CURSOR_SIZES: Array[float] = [1.0, 1.25, 1.5, 2.0]   ## the mouse cursor, times its 1080p size (owner 2026-12-03)
const GLYPHS: Array[String] = ["xbox", "playstation"]

## What each quality preset sets.
const PRESETS := {
	"low": {"shadows": "low", "ao": "low", "aa": "fxaa"},
	"medium": {"shadows": "medium", "ao": "medium", "aa": "msaa2"},
	"high": {"shadows": "high", "ao": "high", "aa": "msaa2"},
	"ultra": {"shadows": "ultra", "ao": "ultra", "aa": "msaa4"},
}

const DEFAULTS := {
	"video": {
		"window_mode": "windowed", "resolution": "1600x900", "screen": -1, "vsync": "on", "max_fps": 0, "background_fps": 30,
		"upscaler": "fsr1", "render_scale": 1.0, "quality": "high", "shadows": "high", "ao": "high", "aa": "msaa2",
		"brightness": 1.0, "show_fps": false,
	},
	"audio": {
		"master": 100, "music": 80, "sfx": 100, "voice": 100, "ambience": 90, "mute_unfocused": false,
		"output_device": "Default", "input_device": "Default",
	},
	"interface": {
		"text_size": 1.0, "hud_scale": 1.0, "glyph_set": "xbox", "rarity_letters": true, "damage_numbers": true,
		"compare_start_off": false, "ai_icons": true, "cursor_color": "ember", "cursor_size": 1.0,
	},
	"gameplay": {
		"hit_stop": true, "lock_jump_on_kill": true, "auto_equip": true,
	},
	"controls": {
		"stick_deadzone": 0.2, "bindings": {},
	},
}

## Settings that are a Tuning value of the same meaning: Tuning keeps being where the game reads them.
const TUNING := {
	"interface/text_size": "text_size", "interface/glyph_set": "glyph_set", "interface/rarity_letters": "rarity_letters",
	"interface/damage_numbers": "damage_numbers", "interface/compare_start_off": "compare_start_off",
	"interface/ai_icons": "ai_icons", "interface/cursor_color": "cursor_color", "interface/cursor_size": "cursor_size", "gameplay/hit_stop": "hit_stop", "gameplay/lock_jump_on_kill": "lock_jump_on_kill", "gameplay/auto_equip": "auto_equip",
	"controls/stick_deadzone": "stick_deadzone",
}

var path := DEFAULT_PATH     ## "" = memory only
var values := {}
var focused := true
var saves := 0               ## how many times the file was written (tests read it)
var brightness: BrightnessLayer
var fps: CanvasLayer         ## Video > Show frame rate

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ensure_buses()
	brightness = BrightnessLayer.new()
	brightness.name = "Brightness"
	add_child(brightness)
	# Load after the autoload scripts compile. A static FpsLayer reference can crash Godot at shutdown.
	fps = load("res://scripts/ui/fps_layer.gd").new()
	fps.name = "Fps"
	fps.visible = false
	add_child(fps)
	values = _defaults()
	if agent_run():
		path = ""
	load_file()
	apply_all()

## True for a run that must not touch the owner's file: headless (tests, tools), `-- save=off` or `-- settings=off`, or
## any scene under res://tools/ (captures, benches and tests on a virtual display).
static func agent_run() -> bool:
	if DisplayServer.get_name() == "headless":
		return true
	var user := OS.get_cmdline_user_args()
	if "save=off" in user or "settings=off" in user:
		return true
	for a: String in OS.get_cmdline_args():
		if a.begins_with("res://tools/") or a.begins_with("tools/"):
			return true
	return false

func _defaults() -> Dictionary:
	return DEFAULTS.duplicate(true)

## Reads `path` over the defaults (unknown keys are dropped, wrong types fall back to the default).
func load_file() -> void:
	values = _defaults()
	if path == "" or not FileAccess.file_exists(path):
		return
	var cf := ConfigFile.new()
	if cf.load(path) != OK:
		return
	for section: String in values:
		for key: String in values[section]:
			if cf.has_section_key(section, key):
				var v: Variant = cf.get_value(section, key)
				var d: Variant = values[section][key]
				if typeof(v) == typeof(d) or (typeof(d) in [TYPE_INT, TYPE_FLOAT] and typeof(v) in [TYPE_INT, TYPE_FLOAT]):
					values[section][key] = type_convert(v, typeof(d))

func save_file() -> void:
	if path == "":
		return
	var cf := ConfigFile.new()
	for section: String in values:
		for key: String in values[section]:
			cf.set_value(section, key, values[section][key])
	if cf.save(path) == OK:
		saves += 1

func get_value(section: String, key: String) -> Variant:
	return values.get(section, {}).get(key, DEFAULTS.get(section, {}).get(key))

func default_value(section: String, key: String) -> Variant:
	return DEFAULTS[section][key]

## Sets, applies, saves and signals one value. A quality detail (shadows, ao, aa) turns the preset to "custom"; a
## preset sets its details.
func set_value(section: String, key: String, v: Variant, save := true) -> void:
	values[section][key] = v
	if section == "video" and key == "quality" and PRESETS.has(v):
		for k: String in PRESETS[v]:
			values.video[k] = PRESETS[v][k]
			changed.emit("video", k)
	elif section == "video" and key in ["shadows", "ao", "aa"]:
		values.video.quality = _matching_preset()
		changed.emit("video", "quality")
	apply(section, key)
	if save:
		save_file()
	changed.emit(section, key)

## The Options tab's Apply: several window values (window_mode, resolution, screen) at once, the window changed once,
## one save, then a signal for each.
func set_window(changes: Dictionary) -> void:
	for k: String in changes:
		values.video[k] = changes[k]
	apply_window()
	save_file()
	for k: String in changes:
		changed.emit("video", k)

func _matching_preset() -> String:
	for p: String in PRESETS:
		var all := true
		for k: String in PRESETS[p]:
			if values.video[k] != PRESETS[p][k]:
				all = false
		if all:
			return p
	return "custom"

## Puts one section (or every section) back to its defaults.
func reset(section := "") -> void:
	for s: String in values:
		if section == "" or s == section:
			values[s] = DEFAULTS[s].duplicate(true)
			for k: String in values[s]:
				apply(s, k)
				changed.emit(s, k)
	save_file()

func apply_all() -> void:
	for s: String in values:
		for k: String in values[s]:
			apply(s, k)

func apply(section: String, key: String) -> void:
	var id := section + "/" + key
	if TUNING.has(id):
		var t := get_node_or_null("/root/Tuning")
		if t:
			t.set(TUNING[id], values[section][key])
	match section:
		"interface":
			if key == "cursor_color" or key == "cursor_size":
				GameCursor.apply()       # M+KB pass: the game cursor redraws in the new colour
			elif key == "hud_scale" and fps:
				fps.set_hud_scale(float(values.interface.hud_scale))
		"video": _apply_video(key)
		"audio": _apply_audio(key)
		"controls":
			if key == "bindings":
				apply_bindings()

# --- Video ---------------------------------------------------------------------------------------

func _window_ok() -> bool:
	return DisplayServer.get_name() != "headless"

func _apply_video(key: String) -> void:
	var v: Dictionary = values.video
	var vp := get_tree().root if is_inside_tree() else null
	match key:
		"window_mode", "resolution", "screen":
			apply_window()
		"vsync":
			if _window_ok():
				var m: Array = [DisplayServer.VSYNC_DISABLED, DisplayServer.VSYNC_ENABLED, DisplayServer.VSYNC_ADAPTIVE, DisplayServer.VSYNC_MAILBOX]
				DisplayServer.window_set_vsync_mode(m[maxi(0, VSYNC_MODES.find(v.vsync))])
		"max_fps", "background_fps":
			_apply_fps()
		"upscaler", "render_scale":
			if vp:
				var modes: Array = [Viewport.SCALING_3D_MODE_BILINEAR, Viewport.SCALING_3D_MODE_FSR, Viewport.SCALING_3D_MODE_FSR2]
				var scale := clampf(float(v.render_scale), 0.25, 1.0)
				var up: String = v.upscaler
				# FSR 1 at 100% does nothing but cost a pass; FSR 2 at 100% is its native anti-aliasing, so it stays.
				vp.scaling_3d_mode = modes[maxi(0, UPSCALERS.find(up))] if (scale < 1.0 or up == "fsr2") else Viewport.SCALING_3D_MODE_BILINEAR
				vp.scaling_3d_scale = scale
		"shadows":
			var i := maxi(0, SHADOWS.find(v.shadows))
			RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 4096, 8192][i], true)
			var q: Array = [RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM]
			RenderingServer.directional_soft_shadow_filter_set_quality(q[i])
			RenderingServer.positional_soft_shadow_filter_set_quality(q[i])
			if vp:
				vp.positional_shadow_atlas_size = [1024, 2048, 4096, 8192][i]
		"ao":
			var i := maxi(0, AO.find(v.ao))
			var q: Array = [RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, RenderingServer.ENV_SSAO_QUALITY_LOW, RenderingServer.ENV_SSAO_QUALITY_MEDIUM, RenderingServer.ENV_SSAO_QUALITY_HIGH]
			RenderingServer.environment_set_ssao_quality(q[i], i < 2, 0.5, 2, 50.0, 300.0)
		"aa":
			if vp:
				var aa: String = v.aa
				vp.msaa_3d = Viewport.MSAA_4X if aa == "msaa4" else (Viewport.MSAA_2X if aa == "msaa2" else Viewport.MSAA_DISABLED)
				vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if aa == "fxaa" else (Viewport.SCREEN_SPACE_AA_SMAA if aa == "smaa" else Viewport.SCREEN_SPACE_AA_DISABLED)
				vp.use_taa = aa == "taa"
		"brightness":
			if brightness:
				brightness.set_gamma(float(v.brightness))
		"show_fps":
			if fps:
				fps.set_shown(bool(v.show_fps))

## The windowed sizes to offer on this screen: the list's sizes that fit, and the screen's own.
func resolutions() -> Array[String]:
	var out: Array[String] = []
	var screen := screen_size()
	for r in RESOLUTIONS:
		var s := parse_size(r)
		if screen == Vector2i.ZERO or (s.x <= screen.x and s.y <= screen.y):
			out.append(r)
	if screen != Vector2i.ZERO:
		var own := "%dx%d" % [screen.x, screen.y]
		if not own in out:
			out.append(own)
			out.sort_custom(func(a: String, b: String) -> bool: return parse_size(a).x * 10000 + parse_size(a).y < parse_size(b).x * 10000 + parse_size(b).y)
	var cur: String = values.video.resolution
	if not cur in out:
		out.append(cur)
	return out

func screen_size() -> Vector2i:
	if not _window_ok():
		return Vector2i.ZERO
	return DisplayServer.screen_get_size(_screen())

func _screen() -> int:
	var s := int(values.video.screen)
	return s if s >= 0 and s < DisplayServer.get_screen_count() else DisplayServer.window_get_current_screen()

static func parse_size(r: String) -> Vector2i:
	var p := r.split("x")
	return Vector2i(int(p[0]), int(p[1])) if p.size() == 2 else Vector2i(1600, 900)

## Window mode, size and screen. Windowed: the chosen size, centred on its screen (never bigger than the screen).
func apply_window() -> void:
	if not _window_ok():
		return
	var v: Dictionary = values.video
	var scr := _screen()
	if DisplayServer.window_get_current_screen() != scr:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_current_screen(scr)
	match v.window_mode:
		"borderless":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		"fullscreen":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
		_:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			var size := parse_size(v.resolution)
			var screen := DisplayServer.screen_get_usable_rect(scr)
			size = Vector2i(mini(size.x, screen.size.x), mini(size.y, screen.size.y))
			DisplayServer.window_set_size(size)
			DisplayServer.window_set_position(screen.position + (screen.size - size) / 2)

## "3440 × 1440 borderless" (the window as it is now; the Video page's footer).
func describe_window() -> String:
	if not _window_ok():
		return "headless"
	var s := DisplayServer.window_get_size()
	return "%d × %d" % [s.x, s.y]

func _apply_fps() -> void:
	var bg := int(values.video.background_fps)
	Engine.max_fps = bg if (not focused and bg > 0) else int(values.video.max_fps)

# --- Audio ---------------------------------------------------------------------------------------

## Makes the Music, SFX, Voice and Ambience buses (into Master) if they are missing.
static func ensure_buses() -> void:
	for b in BUSES:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, b)
			AudioServer.set_bus_send(i, "Master")

## The sound card to play on and the microphone to record from, by the names the system gives them ("Default" = the
## system's choice, and it follows the system when that changes). A saved device that is gone falls back to Default.
func _apply_device(key: String) -> void:
	var want := str(values.audio[key])
	if key == "output_device":
		AudioServer.output_device = want if want in AudioServer.get_output_device_list() else "Default"
	else:
		AudioServer.input_device = want if want in AudioServer.get_input_device_list() else "Default"

func _apply_audio(key: String) -> void:
	if key in ["output_device", "input_device"]:
		_apply_device(key)
		return
	if key == "mute_unfocused":
		_apply_mute()
		return
	var bus: String = {"master": "Master", "music": "Music", "sfx": "SFX", "voice": "Voice", "ambience": "Ambience"}.get(key, "")
	var i := AudioServer.get_bus_index(bus)
	if i < 0:
		return
	var pct := clampf(float(values.audio[key]) / 100.0, 0.0, 1.0)
	AudioServer.set_bus_volume_db(i, linear_to_db(pct * pct) if pct > 0.0 else -80.0)   # squared: an even loudness curve
	AudioServer.set_bus_mute(i, pct <= 0.0 or (key == "master" and _muted_unfocused()))

func _muted_unfocused() -> bool:
	return bool(values.audio.mute_unfocused) and not focused

func _apply_mute() -> void:
	AudioServer.set_bus_mute(0, _muted_unfocused() or int(values.audio.master) <= 0)

## The game lost or got the window's focus: quieten and slow down as the settings say.
func set_focused(on: bool) -> void:
	focused = on
	_apply_mute()
	_apply_fps()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		set_focused(false)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		set_focused(true)

# --- Controls ------------------------------------------------------------------------------------

## The actions a player may rebind, in the order the Controls page lists them. Each has a keyboard-and-mouse binding
## and a pad binding; `pad: false` = keyboard and mouse only (no pad button of its own), `kbm: false` the other way.
const REBINDABLE: Array[Dictionary] = [
	{"action": "move_click", "pad": false},
	{"action": "basic_attack", "kbm": false},
	{"action": "skill_1"}, {"action": "skill_2"}, {"action": "skill_3"}, {"action": "skill_4"}, {"action": "skill_5"},
	{"action": "dodge"}, {"action": "drink"}, {"action": "lock"}, {"action": "interact", "pad": false},
	{"action": "stand_still", "pad": false}, {"action": "zoom_toggle"}, {"action": "town_portal"}, {"action": "loot_next", "kbm": false},
	{"action": "map"}, {"action": "inventory", "pad": false}, {"action": "character", "pad": false}, {"action": "skills_menu", "pad": false}, {"action": "journal", "pad": false},
	{"action": "toggle_labels", "pad": false}, {"action": "show_labels", "pad": false}, {"action": "cycle_filter", "pad": false},
]

var _project_events := {}     ## action -> the project's own events (before any rebind)
var _rebound := false         ## the InputMap holds a rebind (until then apply_bindings leaves it alone)

func rebindable(action: String) -> Dictionary:
	for r in REBINDABLE:
		if r.action == action:
			return r
	return {}

static func is_pad_event(e: InputEvent) -> bool:
	return e is InputEventJoypadButton or e is InputEventJoypadMotion

## An event as a short string for the settings file: "key:<physical keycode>", "mouse:<button>", "joyb:<button>",
## "joya:<axis>:<+1 or -1>".
static func event_id(e: InputEvent) -> String:
	if e is InputEventKey:
		var k := e as InputEventKey
		return "key:%d" % (k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode)
	if e is InputEventMouseButton:
		return "mouse:%d" % (e as InputEventMouseButton).button_index
	if e is InputEventJoypadButton:
		return "joyb:%d" % (e as InputEventJoypadButton).button_index
	if e is InputEventJoypadMotion:
		var m := e as InputEventJoypadMotion
		return "joya:%d:%d" % [m.axis, 1 if m.axis_value >= 0.0 else -1]
	return ""

static func event_from_id(id: String) -> InputEvent:
	var p := id.split(":")
	match p[0]:
		"key":
			var k := InputEventKey.new()
			k.physical_keycode = int(p[1]) as Key
			return k
		"mouse":
			var m := InputEventMouseButton.new()
			m.button_index = int(p[1]) as MouseButton
			return m
		"joyb":
			var b := InputEventJoypadButton.new()
			b.button_index = int(p[1]) as JoyButton
			b.device = -1
			return b
		"joya":
			var a := InputEventJoypadMotion.new()
			a.axis = int(p[1]) as JoyAxis
			a.axis_value = 1.0 if int(p[2]) >= 0 else -1.0
			a.device = -1
			return a
	return null

## The project's own events for each rebindable action, read from project.godot (tools/setup_input.gd), so a rebind
## always starts from them whatever else changed the InputMap since.
func _remember_project_events() -> void:
	if not _project_events.is_empty():
		return
	for r in REBINDABLE:
		var key := "input/" + str(r.action)
		if ProjectSettings.has_setting(key):
			_project_events[r.action] = (ProjectSettings.get_setting(key).events as Array).duplicate()

## The action's current binding for pad or keyboard and mouse, as an event id ("" = none).
func binding(action: String, pad: bool) -> String:
	if not InputMap.has_action(action):
		return ""
	for e in InputMap.action_get_events(action):
		if is_pad_event(e) == pad:
			return event_id(e)
	return ""

## Rebinds one side of an action to `id`. If another rebindable action already uses it, the two swap (so nothing is
## ever left unbound by accident). "" clears the side. Returns the action that was swapped, or "".
func rebind(action: String, pad: bool, id: String) -> String:
	_remember_project_events()
	var b: Dictionary = values.controls.bindings
	var old := binding(action, pad)
	var swapped := ""
	if id != "":
		for r in REBINDABLE:
			if r.action != action and binding(r.action, pad) == id:
				swapped = r.action
				b[swapped + ("/pad" if pad else "/kbm")] = old
	b[action + ("/pad" if pad else "/kbm")] = id
	set_value("controls", "bindings", b)
	return swapped

## Back to the project's bindings (tools/setup_input.gd).
func reset_bindings() -> void:
	set_value("controls", "bindings", {})

## Puts the rebinds on the InputMap: each rebindable action starts from the project's events, then each rebound side
## is replaced by its one event.
func apply_bindings() -> void:
	var b: Dictionary = values.controls.bindings
	if b.is_empty() and not _rebound:
		return
	_rebound = true
	_remember_project_events()
	for r in REBINDABLE:
		var action: String = r.action
		if not _project_events.has(action):
			continue
		InputMap.action_erase_events(action)
		for side: String in ["kbm", "pad"]:
			var pad := side == "pad"
			var key := action + "/" + side
			if b.has(key):
				var e := event_from_id(String(b[key]))
				if e:
					InputMap.action_add_event(action, e)
			else:
				for e: InputEvent in _project_events[action]:
					if is_pad_event(e) == pad:
						InputMap.action_add_event(action, e)
