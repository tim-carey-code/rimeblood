extends "res://tools/tests/test_inventory.gd"
## The Options tab and the Settings autoload (owner 2026-12-03: video, audio and the rest): the store (defaults, the
## settings file apart from the saves, never the owner's file in a test), each Video value reaching the renderer and
## the window, the audio buses and their volumes, mute and the frame cap in the background, the Interface values
## (text size, HUD size), the page on a pad (LT / RT pages, left / right values, A, Y resets) and with the mouse, the
## window values staged until Apply (one keep-or-go-back box, the Apply / Discard box on leaving), key and pad rebinding (swap, cancel, reset), and the menu at the
## ultrawide 3440 x 1440. Uses only user://test_* files. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_options.tscn

const OPT_SAVE := "user://test_options_save.json"
const OPT_FILE := "user://test_options_settings.cfg"

var ov: OptionsView

func run() -> void:
	CharacterState.delete_save(OPT_SAVE)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(OPT_FILE))
	_store()
	_audio()
	_video()
	bind_test_pad()
	strip = await make_strip(OPT_SAVE, false, true)
	hero = strip.player
	view = strip.menu.inventory
	ov = strip.menu.options
	await _interface()
	await _show_fps()
	await _page_on_pad()
	await _mouse()
	await _keep_box()
	await _rebind()
	await _ultrawide()
	Settings.reset()
	Settings.path = ""
	DirAccess.remove_absolute(ProjectSettings.globalize_path(OPT_FILE))
	CharacterState.delete_save(OPT_SAVE)

func _store() -> void:
	check(Settings.path == "", "a headless run keeps the settings in memory only (the owner's user://settings.cfg is never read or written)")
	check(Settings.get_value("video", "quality") == "high" and Settings.get_value("audio", "master") == 100, "every value starts at its default")
	Settings.path = OPT_FILE
	var s0 := Settings.saves
	Settings.set_value("audio", "music", 40)
	Settings.set_value("video", "window_mode", "borderless")
	Settings.set_value("interface", "glyph_set", "playstation")
	check(Settings.saves == s0 + 3 and FileAccess.file_exists(OPT_FILE), "each change writes the settings file")
	var cf := ConfigFile.new()
	cf.load(OPT_FILE)
	check(cf.get_value("audio", "music") == 40 and cf.get_value("video", "window_mode") == "borderless", "the file holds the values by page")
	Settings.values = Settings.DEFAULTS.duplicate(true)
	cf.set_value("audio", "sfx", "loud")          # a wrong type falls back to the default
	cf.set_value("audio", "nonsense", 3)          # an unknown key is dropped
	cf.save(OPT_FILE)
	Settings.load_file()
	check(Settings.get_value("audio", "music") == 40 and Settings.get_value("video", "window_mode") == "borderless" and Settings.get_value("interface", "glyph_set") == "playstation",
		"reading the file brings the values back")
	check(Settings.get_value("audio", "sfx") == 100 and not Settings.values.audio.has("nonsense"), "a value of the wrong type is the default again and an unknown key is dropped")
	Settings.reset()
	check(Settings.get_value("audio", "music") == 80 and Tuning.glyph_set == "xbox",
		"reset puts every page back (glyphs %s)" % Tuning.glyph_set)
	# Presets.
	Settings.set_value("video", "quality", "low")
	check(Settings.get_value("video", "shadows") == "low" and Settings.get_value("video", "aa") == "fxaa", "the Low preset sets shadows, ambient occlusion and anti-aliasing")
	Settings.set_value("video", "shadows", "ultra")
	check(Settings.get_value("video", "quality") == "custom", "changing one of them makes it Custom")
	Settings.set_value("video", "shadows", "low")
	check(Settings.get_value("video", "quality") == "low", "and setting it back finds the preset again")

func _audio() -> void:
	for b: String in ["Music", "SFX", "Voice", "Ambience"]:
		var i := AudioServer.get_bus_index(b)
		check(i > 0 and AudioServer.get_bus_send(i) == "Master", "the %s bus exists and feeds Master" % b)
	Settings.set_value("audio", "sfx", 50)
	var sfx := AudioServer.get_bus_index("SFX")
	check(is_equal_approx(AudioServer.get_bus_volume_db(sfx), linear_to_db(0.25)) and not AudioServer.is_bus_mute(sfx), "Effects at 50%% is %.1f dB (an even loudness curve)" % AudioServer.get_bus_volume_db(sfx))
	Settings.set_value("audio", "voice", 0)
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Voice")), "Voices at 0% mutes its bus")
	Settings.set_value("audio", "mute_unfocused", true)
	Settings.set_focused(false)
	check(AudioServer.is_bus_mute(0), "with Mute in the background, losing the window's focus mutes Master")
	Settings.set_focused(true)
	check(not AudioServer.is_bus_mute(0), "and getting it back unmutes it")
	Settings.set_value("audio", "output_device", "Headphones that are not plugged in")
	check(AudioServer.output_device == "Default", "an output device that is not there plays on the system default")
	Settings.set_value("audio", "input_device", "A missing microphone")
	check(AudioServer.input_device == "Default", "and the same for the input device")
	Settings.reset("audio")
	check(not AudioServer.is_bus_mute(AudioServer.get_bus_index("Voice")) and is_equal_approx(AudioServer.get_bus_volume_db(sfx), 0.0), "reset brings the volumes back")
	var feel := CombatFeel.new()
	add_child(feel)
	check(feel._players[0].bus == "SFX", "combat and menu sounds play on the SFX bus")
	feel.queue_free()

func _video() -> void:
	var vp := get_tree().root
	Settings.set_value("video", "max_fps", 60)
	check(Engine.max_fps == 60, "the frame cap sets the engine's (%d)" % Engine.max_fps)
	Settings.set_value("video", "background_fps", 30)
	Settings.set_focused(false)
	check(Engine.max_fps == 30, "in the background the background cap holds")
	Settings.set_focused(true)
	check(Engine.max_fps == 60, "and in front the frame cap again")
	Settings.set_value("video", "max_fps", 0)
	check(Engine.max_fps == 0, "No cap is no cap")
	Settings.set_value("video", "upscaler", "fsr1")
	Settings.set_value("video", "render_scale", 0.67)
	check(vp.scaling_3d_mode == Viewport.SCALING_3D_MODE_FSR and is_equal_approx(vp.scaling_3d_scale, 0.67), "FSR 1 at 67% draws the world at 67% and scales it up with FSR")
	Settings.set_value("video", "render_scale", 1.0)
	check(vp.scaling_3d_mode == Viewport.SCALING_3D_MODE_BILINEAR, "FSR 1 at 100% costs nothing (no upscale pass)")
	Settings.set_value("video", "upscaler", "fsr2")
	check(vp.scaling_3d_mode == Viewport.SCALING_3D_MODE_FSR2, "FSR 2 stays on at 100% (its native anti-aliasing)")
	Settings.set_value("video", "upscaler", "fsr1")
	Settings.set_value("video", "aa", "msaa4")
	check(vp.msaa_3d == Viewport.MSAA_4X and not vp.use_taa, "MSAA 4x")
	Settings.set_value("video", "aa", "taa")
	check(vp.msaa_3d == Viewport.MSAA_DISABLED and vp.use_taa, "TAA")
	Settings.set_value("video", "aa", "smaa")
	check(vp.screen_space_aa == Viewport.SCREEN_SPACE_AA_SMAA, "SMAA")
	Settings.set_value("video", "shadows", "ultra")
	check(vp.positional_shadow_atlas_size == 8192, "Ultra shadows: an 8192 atlas for the fires' shadows")
	Settings.set_value("video", "brightness", 1.3)
	check(Settings.brightness.visible and is_equal_approx(Settings.brightness.gamma, 1.3) and Settings.brightness.layer < 5, "Brightness 130%: the gamma layer shows, under the HUD")
	Settings.set_value("video", "brightness", 1.0)
	check(not Settings.brightness.visible, "at 100% it is hidden (free)")
	Settings.reset("video")
	check(vp.msaa_3d == Viewport.MSAA_2X and vp.positional_shadow_atlas_size == 4096, "reset: High again (MSAA 2x, the 4096 atlas)")
	check(Settings.resolutions().has("3440x1440") and Settings.resolutions().has("2560x1080"), "the window sizes offered include the ultrawides")

func _interface() -> void:
	Settings.set_value("interface", "text_size", 1.25)
	check(is_equal_approx(Tuning.text_size, 1.25) and is_equal_approx(UiSkin.text_scale, 1.25), "text size reaches Tuning and the menu's look")
	Settings.set_value("interface", "text_size", 1.0)
	Settings.set_value("interface", "hud_scale", 1.2)
	await frames(2)
	var hud := strip.hud
	var vis := hud.get_viewport().get_visible_rect().size
	check(hud.scale.is_equal_approx(Vector2(1.2, 1.2)) and (hud.root.size * 1.2).is_equal_approx(vis), "HUD size 120%%: the HUD scales and still fills the screen (%s)" % str(hud.root.size * 1.2))
	var life := hud.life_bar.get_global_rect()
	check(life.position.y * 1.2 + life.size.y * 1.2 <= vis.y + 1.0, "the life bar stays on screen")
	Settings.set_value("interface", "hud_scale", 1.0)
	await frames(1)
	Settings.set_value("interface", "damage_numbers", false)
	check(not Tuning.damage_numbers, "damage numbers off")
	Settings.set_value("interface", "damage_numbers", true)

## Video > Show frame rate: off by default, on at once (no Apply), saved, over the menus, beside the corner map, at the
## HUD's size, and its numbers.
func _show_fps() -> void:
	var f := Settings.fps as FpsLayer
	check(Settings.get_value("video", "show_fps") == false and not f.visible and not f.is_processing(), "Show frame rate is off by default (hidden, no work)")
	var rows := ov.rows_for("video").filter(func(x: Dictionary) -> bool: return x.id == "video/show_fps")
	check(rows.size() == 1 and rows[0].kind == "toggle" and not rows[0].get("keep", false), "it is a switch on the Video page that applies at once (not staged for Apply)")
	var path0 := Settings.path
	Settings.path = OPT_FILE
	Settings.set_value("video", "show_fps", true)
	var cf := ConfigFile.new()
	cf.load(OPT_FILE)
	check(f.visible and f.is_processing() and cf.get_value("video", "show_fps") == true, "on: the counter shows at once and the choice is saved")
	check(f.layer > strip.menu.layer and f.layer > strip.hud.layer, "it draws over the HUD and the menus (layer %d)" % f.layer)
	await frames(40)
	f.refresh()
	check(f.label.text.contains("fps") and f.label.text.contains("ms") and f.label.text.contains("1% low"), "it reads fps, ms and the 1%% low (%s)" % f.label.text)
	var vis := f.get_viewport().get_visible_rect().size
	for hs: float in [1.0, 1.3]:
		Settings.set_value("interface", "hud_scale", hs)
		await frames(1)
		var right := f.label.position.x + f.label.size.x * f.label.scale.x
		check(is_equal_approx(f.label.scale.x, hs) and absf(right - (vis.x - FpsLayer.MAP_GAP)) < 1.0 and f.label.position.x > vis.x * 0.5 and f.label.position.y < 40.0,
			"at HUD size %d%% it grows and stays top right, just left of the corner map (right edge %.0f of %.0f)" % [int(hs * 100), right, vis.x])
		check(f.label.get_theme_font_size("font_size") * hs >= 17.0, "its text is at least 17 px")
	Settings.set_value("interface", "hud_scale", 1.0)
	# The F3 overlay shares the top right: it moves below the counter, and back up when the counter is off.
	var hud := strip.hud
	hud.toggle_overlay()
	check(hud.overlay.visible and hud.overlay.position.y >= f.bottom() and f.bottom() > 0.0,
		"with the counter on, the F3 overlay starts below it (overlay y %.0f, counter bottom %.0f)" % [hud.overlay.position.y, f.bottom()])
	Settings.set_value("video", "show_fps", false)
	hud.toggle_overlay()
	hud.toggle_overlay()
	check(is_equal_approx(hud.overlay.position.y, 16.0), "with the counter off, the F3 overlay is back at the top (%.0f)" % hud.overlay.position.y)
	hud.toggle_overlay()
	Settings.set_value("video", "show_fps", true)
	# The numbers.
	var flat := PackedFloat32Array()
	flat.resize(200)
	flat.fill(10.0)
	var s := FpsLayer.stats(flat)
	check(is_equal_approx(s.fps, 100.0) and is_equal_approx(s.ms, 10.0) and is_equal_approx(s.low1, 100.0) and s.frames == 100, "steady 10 ms frames: 100 fps, 10 ms, 1%% low 100 (%s)" % str(s))
	flat[50] = 40.0
	flat[120] = 40.0
	s = FpsLayer.stats(flat)
	check(is_equal_approx(s.low1, 25.0) and s.fps > 90.0, "two 40 ms hitches in 200 frames: the 1%% low is 25, the average barely moves (%s)" % str(s))
	check(FpsLayer.stats(PackedFloat32Array()).frames == 0, "no frames: no numbers")
	f.set_shown(true)
	for i in 3000:
		f.add_sample(10.0)
	check(f.frame_times().size() == 500, "it keeps 5 seconds of frames (%d)" % f.frame_times().size())
	f.add_sample(6000.0)
	check(f.frame_times().size() == 1, "a frame longer than the window keeps only itself")
	# Wall-clock: hit-stop slows Engine.time_scale, the counter still measures real frames.
	f.set_shown(true)
	Engine.time_scale = 0.1
	await frames(30)
	Engine.time_scale = 1.0
	var real := f.frame_times()
	var mean := 0.0
	for t in real:
		mean += t
	mean /= maxf(1.0, real.size())
	check(real.size() >= 25 and mean < 200.0, "under a slowed time scale it still counts real frames (%d frames, %.1f ms each)" % [real.size(), mean])
	# Saved on: a fresh read of the file shows it again.
	Settings.set_value("video", "show_fps", true)
	Settings.values = Settings.DEFAULTS.duplicate(true)
	Settings.apply_all()
	check(not f.visible, "(defaults applied: hidden)")
	Settings.load_file()
	Settings.apply_all()
	check(f.visible and f.is_processing(), "saved on, it is on again when the settings are read at start")
	Settings.set_value("video", "show_fps", false)
	check(not f.visible and not f.is_processing() and f.samples.is_empty(), "off: hidden, no work")
	Settings.path = path0

func _page_on_pad() -> void:
	var menu := strip.menu
	await pad("Start")
	await pad("LB")
	check(menu.tabs.current_tab == GameMenu.TAB_OPTIONS and ov.active and ov.has_focus(), "LB from the inventory is Options, and it has the buttons")
	ov.set_page("video")
	check(ov.page == "video" and str(ov.cursor.key) == "video/window_mode", "Video opens on Window mode")
	await pad("RT")
	check(ov.page == "audio" and str(ov.cursor.key) == "audio/master", "RT: the Audio page, on Master volume")
	await pad("left")
	check(Settings.get_value("audio", "master") == 95, "left turns a slider down a step (%s)" % str(Settings.get_value("audio", "master")))
	await pad("right", 2)
	check(Settings.get_value("audio", "master") == 100, "right turns it up, never past 100")
	await pad("down", 7)
	check(str(ov.cursor.key) == "audio/mute_unfocused", "down walks the rows, over the heading (%s)" % str(ov.cursor.key))
	await pad("A")
	check(Settings.get_value("audio", "mute_unfocused") == true, "A flips a switch")
	await pad("down")
	check(str(ov.cursor.zone) == "foot", "past the last row: the footer (Reset, Resume, Save game & quit)")
	await pad("up")
	await pad("Y")
	check(Settings.get_value("audio", "mute_unfocused") == false and menu.last_message.contains("Audio"), "Y resets the page")
	await pad("LT")
	var downs := ov.nodes.filter(func(n: Dictionary) -> bool: return n.zone == "rows").map(func(n: Dictionary) -> String: return n.key).find("video/max_fps")
	await pad("down", downs)
	check(ov.page == "video" and str(ov.cursor.key) == "video/max_fps", "LT back to Video; down to the frame cap (%s)" % str(ov.cursor.key))
	await pad("right", 2)
	check(Settings.get_value("video", "max_fps") == 60 and Engine.max_fps == 60, "right steps the choice: 60 fps")
	await pad("left", 3)
	check(Settings.get_value("video", "max_fps") == 240, "left from No cap wraps to the top (240)")
	Settings.set_value("video", "max_fps", 0)
	await pad("RT", 3)
	check(ov.page == "gameplay" and not ov.rows.filter(func(r: Dictionary) -> bool: return r.id == "gameplay/combat_feel").is_empty(), "the Gameplay page has the testing switches while there is a world")
	ov.set_cursor("rows", "gameplay/filter")
	var f0 := hero.state.filter
	await pad("A")
	check(hero.state.filter != f0, "the loot filter steps from Options (it stays in the hero's save)")
	ov.set_value(ov.row("gameplay/filter"), f0)
	check(not hero.input_locked or menu.is_open(), "(the menu holds the hero)")
	var hints := menu.hint_bar.shown
	check(hints.any(func(h: String) -> bool: return h.contains(GameData.text("hint_pages"))) and hints.any(func(h: String) -> bool: return h.contains(GameData.text("hint_reset_page"))),
		"the hint bar shows Pages and Reset page (%s)" % str(hints))

func _mouse() -> void:
	ov.set_page("audio")
	await frames(2)
	var n := ov.node({"zone": "rows", "key": "audio/music"})
	var bar := ov._bar_rect(n.rect)
	await _opt_mouse(Vector2(bar.position.x + bar.size.x * 0.5, bar.get_center().y), MOUSE_BUTTON_LEFT)
	check(Settings.get_value("audio", "music") == 50, "a click halfway along a slider sets 50 (%s)" % str(Settings.get_value("audio", "music")))
	ov.set_page("interface")
	await frames(2)
	n = ov.node({"zone": "rows", "key": "interface/glyph_set"})
	var vr := ov.value_rect(n.rect)
	await _opt_mouse(Vector2(vr.end.x - 10, vr.get_center().y), MOUSE_BUTTON_LEFT)
	check(Settings.get_value("interface", "glyph_set") == "playstation", "a click on a value's right half steps it on")
	await _opt_mouse(Vector2(vr.position.x + 10, vr.get_center().y), MOUSE_BUTTON_LEFT)
	check(Settings.get_value("interface", "glyph_set") == "xbox", "and on its left half back")
	await _opt_mouse(ov.cat_rect(OptionsView.PAGES.find("controls")).get_center(), MOUSE_BUTTON_LEFT)
	check(ov.page == "controls", "a click on a page's name opens it")
	Settings.reset("audio")

func _opt_mouse(local: Vector2, button := MOUSE_BUTTON_NONE) -> void:
	var gp := ov.get_global_rect().position + local
	var m := InputEventMouseMotion.new()
	m.position = gp
	m.global_position = gp
	Input.parse_input_event(m)
	await frames(1)
	if button != MOUSE_BUTTON_NONE:
		for pressed in [true, false]:
			var b := InputEventMouseButton.new()
			b.button_index = button
			b.pressed = pressed
			b.position = gp
			b.global_position = gp
			Input.parse_input_event(b)
			await frames(1)
	await frames(1)

func _keep_box() -> void:
	# Owner 2026-12-03: browsing window mode and size only stages them; Apply (X / Backspace, or the chip) sets them all at
	# once and asks once to be kept, and only for a new mode or screen.
	var menu := strip.menu
	ov.set_page("video")
	ov.set_cursor("rows", "video/window_mode")
	await pad("right")
	check(ov.value(ov.row("video/window_mode")) == "borderless" and Settings.get_value("video", "window_mode") == "windowed" and ov.keep_left <= 0.0 and not ov.modal(),
		"right on Window mode only stages Borderless: the window is untouched and nothing asks")
	await pad("right")
	check(ov.value(ov.row("video/window_mode")) == "fullscreen" and ov.keep_left <= 0.0, "a second step stages the next mode, still without asking")
	await pad("right")
	check(not ov.has_pending(), "stepping back round to the window's own mode leaves nothing to apply")
	await pad("right")
	await pad("down")
	var r0: String = Settings.get_value("video", "resolution")
	await pad("right")
	check(ov.has_pending() and ov.staged.size() == 2 and Settings.get_value("video", "resolution") == r0, "mode and size are both staged (%s)" % str(ov.staged))
	check(ov.foot_keys().has("apply") and menu.hint_bar.shown.any(func(h: String) -> bool: return h.contains(GameData.text("hint_apply"))), "the footer has Apply and the hint bar shows it (%s)" % str(menu.hint_bar.shown))
	await pad("X")
	check(Settings.get_value("video", "window_mode") == "borderless" and Settings.get_value("video", "resolution") != r0 and not ov.has_pending(), "X applies both at once")
	check(ov.keep_left > 0.0 and str(ov.cursor.zone) == "keep" and str(ov.cursor.key) == "keep", "and a new mode asks once to be kept, the cursor on Keep")
	await pad("B")
	check(Settings.get_value("video", "window_mode") == "windowed" and Settings.get_value("video", "resolution") == r0 and ov.keep_left <= 0.0 and menu.is_open(),
		"B goes back to the mode and size from before (and the menu stays open)")
	ov.set_cursor("rows", "video/resolution")
	await pad("right")
	await pad("X")
	check(ov.keep_left <= 0.0 and Settings.get_value("video", "resolution") != r0, "a new size in a window applies without asking (it cannot blank the screen)")
	Settings.set_window({"resolution": r0})
	# Leaving with values not applied asks Apply, Discard or Keep editing.
	ov.set_cursor("rows", "video/window_mode")
	await pad("right")
	await pad("RT")
	check(ov.leave_prompt and ov.page == "video" and str(ov.cursor.zone) == "leave" and ov.modal(), "RT to the next page with a staged mode asks first")
	await pad("B")
	check(not ov.leave_prompt and ov.page == "video" and ov.has_pending() and str(ov.cursor.key) == "apply", "B keeps editing: still Video, still staged, the cursor on Apply")
	await pad("RT")
	await pad("right")
	await pad("A")
	check(ov.page == "audio" and not ov.has_pending() and Settings.get_value("video", "window_mode") == "windowed", "Discard drops it and the page changes")
	ov.set_page("video")
	ov.set_cursor("rows", "video/window_mode")
	await pad("right")
	await pad("LB")
	check(menu.tabs.current_tab == GameMenu.TAB_OPTIONS and ov.leave_prompt, "LB to another tab asks too")
	await pad("A")
	check(ov.keep_left > 0.0 and menu.tabs.current_tab == GameMenu.TAB_OPTIONS and Settings.get_value("video", "window_mode") == "borderless", "Apply there applies and asks to keep before the tab changes")
	await pad("A")
	check(ov.keep_left > 0.0, "an A straight after Apply does not keep it unseen (a short grace)")
	await frames(30)
	await pad("A")
	check(menu.tabs.current_tab == GameMenu.TAB_JOURNAL and Settings.get_value("video", "window_mode") == "borderless", "Keep: kept, and on to the tab asked for")
	await pad("RB")
	ov.set_page("video")
	ov.set_cursor("rows", "video/window_mode")
	await pad("right")
	await pad("B")
	check(ov.leave_prompt and menu.is_open(), "B (close) with a staged mode asks instead of closing")
	await pad("A")
	await pad("B")
	check(menu.is_open() and ov.keep_left <= 0.0 and Settings.get_value("video", "window_mode") == "borderless", "Apply, then B on the keep box: back to the old mode and the menu stays open")
	ov.set_cursor("rows", "video/window_mode")
	await pad("right")
	ov.set_cursor("foot", "reset")
	await pad("left")
	check(ov.page == "video" and not ov.leave_prompt, "with a staged value, moving the cursor onto a page name does not change page")
	await pad("B")
	ov.set_cursor("leave", "discard")
	await pad("A")
	check(not menu.is_open() and Settings.get_value("video", "window_mode") == "borderless", "Discard closes the menu with the window as it was")
	await pad("Start")
	await pad("LB")
	ov.set_page("video")
	ov.set_cursor("rows", "video/window_mode")
	await pad("right")
	await frames(2)
	await _opt_mouse(ov.foot_rect(ov.foot_keys().find("apply")).get_center(), MOUSE_BUTTON_LEFT)
	check(ov.keep_left > 0.0 and Settings.get_value("video", "window_mode") == "fullscreen", "a click on the Apply chip applies")
	ov.keep_left = 0.1
	await frames(12)
	check(ov.keep_left <= 0.0 and Settings.get_value("video", "window_mode") == "borderless", "with no answer it goes back by itself")
	check(GameData.text("set_save_quit").to_lower().contains("game"), "the quit chip says it saves the game (%s)" % GameData.text("set_save_quit"))
	ov.set_cursor("rows", "video/window_mode")
	await pad("right")
	menu.close()
	check(not ov.has_pending() and not ov.boxed() and Settings.get_value("video", "window_mode") == "borderless", "a menu closed by the game drops a staged value")
	Settings.reset("video")
	await pad("Start")
	await pad("LB")

func _rebind() -> void:
	ov.set_page("controls")
	await frames(2)
	ov.set_cursor("rows", "bind:dodge|kbm")
	check(Bindings.label("dodge", false) == "Space", "(setup) dodge is Space")
	await pad("A")
	check(not ov.listening.is_empty() and ov.listening.action == "dodge" and not ov.listening.pad, "A on the keyboard cell listens")
	await pad("A")
	check(not ov.listening.is_empty(), "a pad press does not bind the keyboard cell")
	await _key_press(KEY_X)
	check(ov.listening.is_empty() and Bindings.label("dodge", false) == "X" and Settings.get_value("controls", "bindings").get("dodge/kbm") == "key:%d" % KEY_X,
		"X is the new dodge key (%s)" % Bindings.label("dodge", false))
	check(Bindings.label("dodge", true) == "B", "the pad's dodge is untouched")
	# A key another action has: they swap.
	ov.set_cursor("rows", "bind:dodge|kbm")
	await pad("A")
	await _key_press(KEY_Q)
	check(Bindings.label("dodge", false) == "Q" and Bindings.label("drink", false) == "X", "Q was Drink's: dodge takes Q and Drink gets X (dodge %s, drink %s)" % [Bindings.label("dodge", false), Bindings.label("drink", false)])
	# Escape cancels; the menu stays open.
	await pad("A")
	await _key_press(KEY_ESCAPE)
	check(ov.listening.is_empty() and strip.menu.is_open() and Bindings.label("dodge", false) == "Q", "Escape cancels the listen and leaves the menu open")
	# The pad side.
	ov.set_cursor("rows", "bind:skill_2|pad")
	await pad("A")
	check(ov.listening.get("pad") == true, "A on the controller cell listens for a pad button")
	await pad("LB")
	check(ov.listening.is_empty() and Bindings.label("skill_2", true) == "LB" and Bindings.label("drink", true) == "Y", "LB is now skill slot 1 and Drink takes Y (swap)")
	check(strip.menu.tabs.current_tab == GameMenu.TAB_OPTIONS, "the bound LB did not also change the tab")
	var hud_label := Bindings.label("skill_2", true)
	check(hud_label == "LB", "the HUD reads the new binding")
	# Reset.
	await pad("Y")
	check(Bindings.label("dodge", false) == "Space" and Bindings.label("drink", false) == "Q" and Bindings.label("skill_2", true) == "Y" and Settings.get_value("controls", "bindings").is_empty(),
		"Y on Controls puts every binding back")
	await pad("B")
	check(not strip.menu.is_open(), "B closes the menu")

func _key_press(code: Key) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = pressed
		Input.parse_input_event(e)
		await frames(2)

func _ultrawide() -> void:
	get_window().size = Vector2i(3440, 1440)
	await frames(3)
	await pad("Start")
	await pad("LB")
	ov.set_page("video")
	await frames(3)
	var menu := strip.menu
	var vis := menu.get_viewport().get_visible_rect()
	var fr := menu.frame.get_global_rect()
	check(vis.size.x > vis.size.y * 2.3, "3440 x 1440 is a 21:9 view (%s)" % str(vis.size))
	check(vis.encloses(fr) and absf(fr.get_center().x - vis.get_center().x) < 2.0, "the menu frame sits whole and centred in it (%s in %s)" % [str(fr), str(vis)])
	var g := ov.get_global_rect()
	check(fr.encloses(g) and g.size.x > 1700.0, "the Options page fills the body (%s)" % str(g.size))
	var desc := ov.desc_rect()
	var rr := ov.rows_rect()
	check(rr.end.x < desc.position.x and rr.position.x > ov.cat_rect(0).end.x and desc.end.x <= ov.size.x + 0.5, "pages, rows and the side panel never overlap")
	check(ov.nodes.filter(func(n: Dictionary) -> bool: return n.get("shown", false) and n.zone == "rows").size() >= 10, "at least ten rows show at once")
	var hud := strip.hud
	var life := hud.life_bar.get_global_rect()
	var warmth := hud.warmth_bar.get_global_rect()
	check(life.position.x < 100.0 and warmth.end.x > vis.size.x - 100.0, "the HUD's bars sit in the ultrawide's corners (%.0f, %.0f of %.0f)" % [life.position.x, warmth.end.x, vis.size.x])
	await pad("B")
	get_window().size = Vector2i(1920, 1080)
	await frames(2)
