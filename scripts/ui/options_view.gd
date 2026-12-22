class_name OptionsView
extends CursorView
## The Options tab (owner 2026-12-03: video, audio and the rest, in the way of Diablo IV and Path of Exile): pages down
## the left (Video, Audio, Interface, Gameplay, Controls), the page's rows in the middle, and what the row under the
## cursor does on the right. Values live in the Settings autoload (systems/settings.gd, user://settings.cfg), apart
## from a few that belong to the hero's save (item labels, the loot filter) and the testing switches (not saved).
##
## Pad: LT / RT change page, up / down move, left / right change the value (sliders in steps), A steps a choice on or
## starts a rebind, Y resets the page, B closes. Mouse: hover moves the cursor, a click on a value's left half steps it
## back and on its right half on, a click or drag on a slider sets it, a click on a page names it.
##
## Window mode, window size and screen (the rows marked "keep") are only staged while you browse them (owner
## 2026-12-03: the keep box popping up at every step was awful): Apply (the footer chip, X / Backspace) sets them all at
## once, and asks once to be kept (going back by itself after KEEP_TIME seconds) only when the mode or the screen changed,
## the changes that can leave a blank screen. Leaving the page, the tab or the menu with staged values asks Apply,
## Discard or Keep editing. Every other row applies at once.

const CAT_W := 300.0
const DESC_W := 540.0
const GAP := 28.0
const ROW_H := 54.0
const HEAD_H := 46.0
const FOOT_H := 64.0
const KEEP_TIME := 15.0
const KEEP_GRACE := 0.4             ## Keep does nothing this long after the box opens
const PAGES: Array[String] = ["video", "audio", "interface", "gameplay", "controls"]
const LEAVE_KEYS: Array[String] = ["apply", "discard", "stay"]
const FOOT_TEXT := {"reset": "set_reset", "apply": "set_apply", "resume": "set_resume", "quit": "set_save_quit"}

var page := "video"
var rows: Array = []                  ## the page's rows in order: {id, kind, ...} (heads have kind "head")
var scroll := 0.0
var listening := {}                   ## the bind cell waiting for a press: {action, pad}
var keep_left := 0.0                  ## > 0 while the keep-or-go-back box shows
var _keep_before := {}
var staged := {}                      ## window values chosen but not applied yet: {key: value} ("window_mode", ...)
var leave_prompt := false             ## the Apply / Discard / Keep editing box shows
var _after := Callable()              ## what the leave box (and the keep box after it) does next: change page, close...
var _dragging := false
var _bound_frame := -1                ## the frame a press was taken for a binding: nothing else acts on it

func _ready() -> void:
	super._ready()
	Settings.changed.connect(func(_s: String, _k: String) -> void: queue_redraw())
	resized.connect(func() -> void:
		var c := cursor.duplicate()
		build_nodes()
		cursor = c)

func open() -> void:
	build_rows()
	super.open()
	if node(cursor).is_empty() or str(cursor.get("zone")) != "rows":
		_cursor_first_row()

# --- Rows ------------------------------------------------------------------------------------------------

func _choice(id: String, values: Array, extra := {}) -> Dictionary:
	var d := {"id": id, "kind": "choice", "values": values}
	d.merge(extra)
	return d

func _toggle(id: String, extra := {}) -> Dictionary:
	var d := {"id": id, "kind": "toggle", "values": [false, true]}
	d.merge(extra)
	return d

func _slider(id: String, lo: float, hi: float, step: float, extra := {}) -> Dictionary:
	var d := {"id": id, "kind": "slider", "min": lo, "max": hi, "step": step}
	d.merge(extra)
	return d

func _head(t: String) -> Dictionary:
	return {"id": "head:" + t, "kind": "head", "text": t}

## The rows of `p` (any page; build_rows() takes the current one).
func rows_for(p: String) -> Array:
	var out: Array = []
	match p:
		"video":
			out.append(_head("set_h_display"))
			out.append(_choice("video/window_mode", Array(Settings.WINDOW_MODES), {"keep": true}))
			out.append(_choice("video/resolution", Array(Settings.resolutions()), {"keep": true}))
			if DisplayServer.get_screen_count() > 1:
				var screens: Array = [-1]
				for i in DisplayServer.get_screen_count():
					screens.append(i)
				out.append(_choice("video/screen", screens, {"keep": true}))
			out.append(_choice("video/vsync", Array(Settings.VSYNC_MODES)))
			out.append(_choice("video/max_fps", Array(Settings.FPS_CAPS)))
			out.append(_choice("video/background_fps", Array(Settings.BACKGROUND_FPS)))
			out.append(_toggle("video/show_fps"))
			out.append(_head("set_h_render"))
			out.append(_choice("video/upscaler", Array(Settings.UPSCALERS)))
			out.append(_choice("video/render_scale", Array(Settings.RENDER_SCALES)))
			out.append(_slider("video/brightness", 0.6, 1.6, 0.05))
			out.append(_head("set_h_quality"))
			out.append(_choice("video/quality", ["low", "medium", "high", "ultra"]))
			out.append(_choice("video/shadows", Array(Settings.SHADOWS)))
			out.append(_choice("video/ao", Array(Settings.AO)))
			out.append(_choice("video/aa", Array(Settings.AA)))
		"audio":
			out.append(_head("set_h_volume"))
			for k: String in ["master", "music", "sfx", "voice", "ambience"]:
				out.append(_slider("audio/" + k, 0.0, 100.0, 5.0))
			out.append(_head("set_h_devices"))
			out.append(_choice("audio/output_device", _devices(AudioServer.get_output_device_list(), "output_device")))
			out.append(_choice("audio/input_device", _devices(AudioServer.get_input_device_list(), "input_device")))
			out.append(_head("set_h_audio_other"))
			out.append(_toggle("audio/mute_unfocused"))
		"interface":
			out.append(_head("set_h_text"))
			out.append(_choice("interface/text_size", Array(Settings.TEXT_SIZES)))
			out.append(_choice("interface/glyph_set", Array(Settings.GLYPHS)))
			out.append(_choice("interface/cursor_color", Array(GameCursor.ORDER)))
			out.append(_choice("interface/cursor_size", Array(Settings.CURSOR_SIZES)))
			out.append(_toggle("interface/rarity_letters"))
			out.append(_head("set_h_hud"))
			out.append(_choice("interface/hud_scale", Array(Settings.HUD_SCALES)))
			out.append(_toggle("interface/damage_numbers"))
			if world:
				out.append(_toggle("interface/labels", {"save": true}))
			out.append(_head("set_h_items"))
			out.append(_toggle("interface/ai_icons"))
			out.append(_toggle("interface/compare_start_off"))
		"gameplay":
			out.append(_head("set_h_combat"))
			out.append(_toggle("gameplay/hit_stop"))
			out.append(_toggle("gameplay/lock_jump_on_kill"))
			out.append(_head("set_h_loot"))
			out.append(_toggle("gameplay/auto_equip"))
			if world:
				out.append(_choice("gameplay/filter", Array(CharacterState.FILTERS), {"save": true}))
				out.append(_head("set_h_debug"))
				out.append(_toggle("gameplay/combat_feel", {"session": true}))
				if world.night_look:
					out.append(_toggle("gameplay/whiteout", {"session": true}))
				out.append(_toggle("gameplay/thrall_spike", {"session": true}))
				out.append({"id": "gameplay/crowd", "kind": "choice", "values": [0], "session": true})
		"controls":
			out.append(_head("set_h_pad"))
			out.append(_slider("controls/stick_deadzone", 0.05, 0.5, 0.05))
			out.append(_head("set_h_bindings"))
			for r: Dictionary in Settings.REBINDABLE:
				out.append({"id": "bind:" + str(r.action), "kind": "bind", "action": r.action, "kbm": r.get("kbm", true), "pad": r.get("pad", true)})
	return out

## The system's devices with "Default" first, and the saved one even while it is unplugged (it shows, and plays on
## Default until it is back).
func _devices(list: PackedStringArray, key: String) -> Array:
	var out: Array = ["Default"]
	for d in list:
		if d != "Default" and not d in out:
			out.append(d)
	var saved := str(Settings.get_value("audio", key))
	if not saved in out:
		out.append(saved)
	return out

func build_rows() -> void:
	rows = rows_for(page)
	build_nodes()

func row(id: String) -> Dictionary:
	for r: Dictionary in rows:
		if r.id == id:
			return r
	return {}

## The geometry: the page list (left), the rows (middle, scrolled), the footer chips under the rows, the side panel.
func rows_rect() -> Rect2:
	return Rect2(CAT_W + GAP, 0, size.x - CAT_W - DESC_W - GAP * 2.0, size.y - FOOT_H - 12.0)

func desc_rect() -> Rect2:
	return Rect2(size.x - DESC_W, 0, DESC_W, size.y)

func cat_rect(i: int) -> Rect2:
	return Rect2(0, 84 + i * 62.0, CAT_W, 54)

## The footer's chips: Reset page, Apply (the Video page), Resume, Save game & quit.
func foot_keys() -> Array[String]:
	if page == "video":
		return ["reset", "apply", "resume", "quit"]
	return ["reset", "resume", "quit"]

func foot_rect(i: int) -> Rect2:
	var rr := rows_rect()
	var n := foot_keys().size()
	var w := (rr.size.x - (n - 1) * 16.0) / n
	return Rect2(rr.position.x + i * (w + 16.0), size.y - FOOT_H, w, FOOT_H - 8.0)

func _row_h(r: Dictionary) -> float:
	return (HEAD_H if r.kind == "head" else ROW_H) * lerpf(1.0, UiSkin.text_scale, 0.6)

## Each row's rect in the page's coordinates before the scroll.
func _layout() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var rr := rows_rect()
	var y := rr.position.y
	for r: Dictionary in rows:
		var h := _row_h(r)
		out.append(Rect2(rr.position.x, y, rr.size.x, h))
		y += h + (0.0 if r.kind == "head" else 4.0)
	return out

func content_h() -> float:
	var l := _layout()
	return 0.0 if l.is_empty() else l[-1].end.y - rows_rect().position.y

func build_nodes() -> void:
	nodes = []
	if keep_left > 0.0:
		nodes.append({"zone": "keep", "key": "keep", "rect": _keep_chip(0)})
		nodes.append({"zone": "keep", "key": "revert", "rect": _keep_chip(1)})
		return
	if leave_prompt:
		for i in LEAVE_KEYS.size():
			nodes.append({"zone": "leave", "key": LEAVE_KEYS[i], "rect": _keep_chip(i, LEAVE_KEYS.size())})
		return
	var lay := _layout()
	var rr := rows_rect()
	for i in rows.size():
		var r: Dictionary = rows[i]
		if r.kind == "head":
			continue
		var rect: Rect2 = lay[i]
		rect.position.y -= scroll
		if r.kind == "bind":
			var cells := bind_cells(rect)
			if r.kbm:
				nodes.append({"zone": "rows", "key": r.id + "|kbm", "rect": cells[0], "row": r})
			if r.pad:
				nodes.append({"zone": "rows", "key": r.id + "|pad", "rect": cells[1], "row": r})
		else:
			nodes.append({"zone": "rows", "key": r.id, "rect": rect, "row": r})
	# Off-screen rows keep their nodes (the d-pad walks to them and the list scrolls), but the mouse only finds the
	# ones that show.
	for n: Dictionary in nodes:
		n["shown"] = rr.size.x > 0.0 and rr.size.y > 0.0 and rr.encloses((n.rect as Rect2).abs().grow(-2))
	for i in PAGES.size():
		nodes.append({"zone": "cat", "key": PAGES[i], "rect": cat_rect(i), "shown": true})
	var fk := foot_keys()
	for i in fk.size():
		nodes.append({"zone": "foot", "key": fk[i], "rect": foot_rect(i), "shown": true})

## A bind row's two cells: keyboard and mouse, then the pad.
func bind_cells(rect: Rect2) -> Array[Rect2]:
	var x := rect.position.x + rect.size.x * 0.44
	var w := (rect.end.x - x - 12.0) * 0.5
	return [Rect2(x, rect.position.y + 4, w - 6, rect.size.y - 8), Rect2(x + w + 6, rect.position.y + 4, w - 6, rect.size.y - 8)]

func node_at(p: Vector2) -> Dictionary:
	for n: Dictionary in nodes:
		if n.get("shown", true) and (n.rect as Rect2).has_point(p):
			return n
	return {}

func _cursor_first_row() -> void:
	for n: Dictionary in nodes:
		if n.zone == "rows":
			set_cursor("rows", n.key)
			return

func cursor_row() -> Dictionary:
	var n := node(cursor)
	return n.get("row", {})

# --- Values --------------------------------------------------------------------------------------------------

func _sk(id: String) -> PackedStringArray:
	return id.split("/")

## A row's current value.
func value(r: Dictionary) -> Variant:
	var id: String = r.id
	match id:
		"interface/labels": return world.player.state.labels
		"gameplay/filter": return world.player.state.filter
		"gameplay/combat_feel": return Tuning.combat_feel
		"gameplay/whiteout": return Tuning.whiteout
		"gameplay/thrall_spike": return Tuning.thrall_debug_full
		"gameplay/crowd": return 0
	var p := _sk(id)
	if r.get("keep", false) and staged.has(p[1]):
		return staged[p[1]]
	return Settings.get_value(p[0], p[1])

## Sets a row's value (and applies it).
func set_value(r: Dictionary, v: Variant) -> void:
	var id: String = r.id
	match id:
		"interface/labels":
			if bool(v) != world.player.state.labels:
				menu.toggle_labels()
		"gameplay/filter":
			while world.player.state.filter != str(v):
				menu.cycle_filter()
		"gameplay/combat_feel":
			if bool(v) != Tuning.combat_feel:
				world.set_combat_feel(bool(v))
		"gameplay/whiteout":
			if world.look and bool(v) != Tuning.whiteout:
				world.look.set_whiteout(bool(v))
		"gameplay/thrall_spike":
			Tuning.thrall_debug_full = bool(v)
		"gameplay/crowd":
			world.crowd.next_preset()
		_:
			var p := _sk(id)
			if r.get("keep", false):
				if Settings.get_value(p[0], p[1]) == v:
					staged.erase(p[1])
				else:
					staged[p[1]] = v
				build_nodes()
			else:
				Settings.set_value(p[0], p[1], v)
	queue_redraw()

func _index(r: Dictionary) -> int:
	var v: Variant = value(r)
	var vals: Array = r["values"]
	for i in vals.size():
		if typeof(vals[i]) == TYPE_FLOAT and typeof(v) in [TYPE_FLOAT, TYPE_INT]:
			if is_equal_approx(float(vals[i]), float(v)):
				return i
		elif vals[i] == v:
			return i
	return -1

## Left / right on a row: the previous / next choice (wrapping), or a slider step.
func step(r: Dictionary, dir: int) -> void:
	match r.kind:
		"choice", "toggle":
			var vals: Array = r["values"]
			var i := _index(r)
			var n := wrapi(i + dir, 0, vals.size()) if i >= 0 else (0 if dir > 0 else vals.size() - 1)
			if world:
				world.ui_sound("ui_tab")
			set_value(r, vals[n])
		"slider":
			var v := clampf(snappedf(float(value(r)) + dir * float(r.step), float(r.step)), float(r.min), float(r.max))
			set_value(r, _typed(r, v))

func _typed(r: Dictionary, v: float) -> Variant:
	var p := _sk(r.id)
	if p.size() == 2 and Settings.DEFAULTS.has(p[0]) and typeof(Settings.DEFAULTS[p[0]].get(p[1])) == TYPE_INT:
		return int(round(v))
	return v

## How a value reads.
func value_text(r: Dictionary, v: Variant) -> String:
	var id: String = r.id
	if r.kind == "toggle":
		return GameData.text("setv_on" if v else "setv_off")
	match id:
		"video/resolution":
			var s := Settings.parse_size(str(v))
			return "%d × %d" % [s.x, s.y]
		"video/screen":
			return GameData.text("setv_screen_auto") if int(v) < 0 else GameData.text("setv_screen") % (int(v) + 1)
		"video/max_fps":
			return GameData.text("setv_no_cap") if int(v) == 0 else GameData.text("setv_fps") % int(v)
		"video/background_fps":
			return GameData.text("setv_same") if int(v) == 0 else GameData.text("setv_fps") % int(v)
		"video/render_scale", "video/brightness", "interface/text_size", "interface/hud_scale", "interface/cursor_size":
			return "%d%%" % int(round(float(v) * 100.0))
		"controls/stick_deadzone":
			return "%d%%" % int(round(float(v) * 100.0))
		"gameplay/filter":
			return GameData.text("filter_" + str(v))
		"audio/output_device", "audio/input_device":
			return GameData.text("setv_default_device") if str(v) == "Default" else str(v)
		"gameplay/crowd":
			return world.crowd.describe()
	if typeof(v) in [TYPE_INT, TYPE_FLOAT]:
		return str(int(round(float(v))))
	return GameData.text("setv_" + str(v))

func label_of(r: Dictionary) -> String:
	if r.kind == "bind":
		return GameData.text("action_" + str(r.action)) if GameData.has_text("action_" + str(r.action)) else str(r.action).capitalize()
	return GameData.text("set_" + str(r.id).replace("/", "_"))

func desc_of(r: Dictionary) -> String:
	if r.kind == "bind" and not listening.is_empty() and listening.action == r.action:
		return GameData.text("setd_listening_pad" if listening.pad else "setd_listening_kbm") % label_of(r)
	if r.kind == "bind":
		return GameData.text("setd_controls_bind")
	var k := "setd_" + str(r.id).replace("/", "_")
	return GameData.text(k) if GameData.has_text(k) else ""

# --- Pages, reset, the keep box ---------------------------------------------------------------------------------

func set_page(p: String) -> void:
	if p == page or not p in PAGES:
		return
	ask_leave(_set_page.bind(p))

func _set_page(p: String) -> void:
	page = p
	scroll = 0.0
	listening = {}
	build_rows()
	_cursor_first_row()
	if world:
		world.ui_sound("ui_tab")

func jump_zone(dir: int) -> void:
	if boxed() or _eaten():
		return
	set_page(PAGES[wrapi(PAGES.find(page) + dir, 0, PAGES.size())])

## Y / the Reset chip: the page's saved values back to their defaults.
func reset_page() -> void:
	staged = {}
	if page == "controls":
		Settings.reset_bindings()
	if Settings.DEFAULTS.has(page):
		var before := {}
		if page == "video":
			for k: String in ["window_mode", "resolution", "screen"]:
				before[k] = Settings.get_value("video", k)
		Settings.reset(page)
		if page == "video":
			for k: String in before:
				if before[k] != Settings.get_value("video", k):
					_ask_keep(before)
					break
	if menu:
		menu.apply_options()
		menu.show_message(GameData.text("set_msg_reset") % GameData.text("set_page_" + page))
	build_rows()

# --- Staged window values: Apply, Discard, the leave box -------------------------------------------------------

## True while window values wait for Apply.
func has_pending() -> bool:
	return not staged.is_empty()

## True while the keep box or the leave box shows (they hold the buttons).
func boxed() -> bool:
	return keep_left > 0.0 or leave_prompt

## Apply: every staged window value at once. Asks to be kept when the mode or the screen changed (a new size in a
## window cannot blank the screen). Returns true when the keep box shows.
func apply_staged() -> bool:
	if staged.is_empty():
		if menu:
			menu.show_message(GameData.text("set_msg_nothing"))
		return false
	var before := {}
	for k: String in ["window_mode", "resolution", "screen"]:
		before[k] = Settings.get_value("video", k)
	var risky := false
	for k: String in ["window_mode", "screen"]:
		if staged.has(k) and staged[k] != before[k]:
			risky = true
	var changes := staged
	staged = {}
	Settings.set_window(changes)
	if world:
		world.ui_sound("ui_select")
	if menu:
		menu.show_message(GameData.text("set_msg_applied"))
	if risky:
		_ask_keep(before)
	else:
		build_nodes()
	return risky

## Drops the staged window values (the rows show the window as it is again).
func discard_staged() -> void:
	staged = {}
	build_nodes()
	queue_redraw()

## Runs `then` now, or (with staged window values) first asks Apply, Discard or Keep editing and runs it after Apply
## or Discard (after the keep box, when Apply shows one).
func ask_leave(then: Callable) -> void:
	if boxed():
		return
	if staged.is_empty():
		then.call()
		return
	_after = then
	leave_prompt = true
	build_nodes()
	set_cursor("leave", "apply")
	if world:
		world.ui_sound("ui_open")

## The leave box's answer: "apply", "discard" or "stay" (Keep editing: nothing happens, the cursor goes to Apply).
func finish_leave(choice: String) -> void:
	if not leave_prompt:
		return
	leave_prompt = false
	var then := _after
	_after = Callable()
	match choice:
		"apply":
			if apply_staged():
				_after = then           # the keep box answers first, then the page changes or the menu closes
				return
			then.call()
		"discard":
			discard_staged()
			then.call()
		_:
			build_nodes()
			set_cursor("foot", "apply")

## The menu closes (from the game, not a choice in the menu): a staged value is dropped, any box closes.
func menu_closed() -> void:
	listening = {}
	if keep_left > 0.0:
		_after = Callable()
		finish_keep(false)
	leave_prompt = false
	_after = Callable()
	staged = {}

func _ask_keep(before: Dictionary) -> void:
	_keep_before = before
	keep_left = KEEP_TIME
	_armed = false                     # A must be let go first
	build_nodes()
	set_cursor("keep", "keep")

func _keep_box() -> Rect2:
	var s := Vector2(760, 230)
	return Rect2((size - s) * 0.5, s)

## Chip `i` of `n` along the bottom of the keep or leave box.
func _keep_chip(i: int, n := 2) -> Rect2:
	var b := _keep_box()
	var w := (b.size.x - 80.0 - (n - 1) * 20.0) / n
	return Rect2(b.position.x + 40 + i * (w + 20.0), b.end.y - 84, w, 56)

## Keep (true) or go back to the window settings from before the change.
func finish_keep(keep: bool) -> void:
	if keep_left <= 0.0:
		return
	if keep and keep_left > KEEP_TIME - KEEP_GRACE:
		return                          # the press that applied (a double click, A held) must not also keep it unseen
	keep_left = 0.0
	if not keep:
		_after = Callable()             # Go back (or no answer) means stay: the page change or close asked for is dropped
		for k: String in _keep_before:
			Settings.values.video[k] = _keep_before[k]
		Settings.apply_window()
		Settings.save_file()
		for k: String in _keep_before:
			Settings.changed.emit("video", k)
	_keep_before = {}
	build_rows()
	set_cursor("rows", "video/window_mode")
	var then := _after
	_after = Callable()
	if then.is_valid():
		then.call()

# --- Rebinding ----------------------------------------------------------------------------------------------------

func start_listen(action: String, pad: bool) -> void:
	listening = {"action": action, "pad": pad}
	if world:
		world.ui_sound("ui_select")
	queue_redraw()

## While a bind cell listens, the next press on its side is the new binding; Escape or Start cancels. Every press is
## eaten so nothing else in the menu acts on it.
func _input(event: InputEvent) -> void:
	if listening.is_empty() or not is_visible_in_tree():
		return
	if not event.is_pressed() or event.is_echo():
		if event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton:
			get_viewport().set_input_as_handled()
		return
	var pad: bool = listening.pad
	var cancel := (event is InputEventKey and (event as InputEventKey).physical_keycode == KEY_ESCAPE) \
		or (event is InputEventJoypadButton and (event as InputEventJoypadButton).button_index == JOY_BUTTON_START)
	if cancel:
		listening = {}
		get_viewport().set_input_as_handled()
		queue_redraw()
		return
	var ok := false
	if pad:
		ok = event is InputEventJoypadButton or (event is InputEventJoypadMotion and (event as InputEventJoypadMotion).axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT] and absf((event as InputEventJoypadMotion).axis_value) > 0.6)
	else:
		ok = event is InputEventKey or event is InputEventMouseButton
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and str(listening.action) != "zoom_in":
		ok = false
	if not ok:
		if not (event is InputEventJoypadMotion or event is InputEventMouseMotion):
			get_viewport().set_input_as_handled()
		return
	get_viewport().set_input_as_handled()
	bind_event(str(listening.action), pad, event)

## Puts `event` on one side of `action` (swapping with any action that had it) and ends the listen.
func bind_event(action: String, pad: bool, event: InputEvent) -> void:
	var swapped := Settings.rebind(action, pad, Settings.event_id(event))
	listening = {}
	_armed = false                     # the press that bound A must not also act on the cell
	_bound_frame = Engine.get_process_frames()
	if world:
		world.ui_sound("ui_select")
	if menu:
		if swapped != "":
			menu.show_message(GameData.text("set_msg_swapped") % label_of({"kind": "bind", "action": swapped}))
		else:
			menu.show_message(GameData.text("set_msg_bound") % [label_of({"kind": "bind", "action": action}), Bindings.label(action, pad)])
	queue_redraw()

# --- Cursor and actions (CursorView) ------------------------------------------------------------------------------

func _eaten() -> bool:
	return not listening.is_empty() or _bound_frame == Engine.get_process_frames()

func move(dir: Vector2i) -> void:
	if _eaten():
		return
	var zone := str(cursor.get("zone", ""))
	if zone == "keep" or zone == "leave" or zone == "foot" or zone == "cat":
		super.move(dir)
		if str(cursor.get("zone")) == "cat" and not boxed() and not has_pending():
			set_page(str(cursor.key))
		return
	var r := cursor_row()
	if dir.x != 0:
		if r.get("kind") == "bind":
			var other := str(r.id) + ("|pad" if dir.x > 0 else "|kbm")
			if not node({"zone": "rows", "key": other}).is_empty():
				set_cursor("rows", other)
		elif not r.is_empty():
			step(r, dir.x)
		return
	# Up / down: by order, keeping a bind row's column; past the last row, the footer.
	var keys: Array = []
	for n: Dictionary in nodes:
		if n.zone == "rows" and (n.row.kind != "bind" or str(n.key).ends_with("|kbm") or not n.row.kbm):
			keys.append(n)
	var at := -1
	for i in keys.size():
		if keys[i].row.id == r.get("id"):
			at = i
	var to := at + dir.y
	if to >= keys.size():
		set_cursor("foot", "reset")
		return
	if to < 0:
		return
	var tn: Dictionary = keys[to]
	var key: String = tn.key
	if tn.row.kind == "bind":
		var side := "|pad" if str(cursor.key).ends_with("|pad") else "|kbm"
		if not node({"zone": "rows", "key": str(tn.row.id) + side}).is_empty():
			key = str(tn.row.id) + side
	set_cursor("rows", key)

func cursor_moved() -> void:
	# Keep the cursor's row in view.
	if str(cursor.get("zone")) != "rows":
		return
	var n := node(cursor)
	if n.is_empty():
		return
	var rr := rows_rect()
	var rect: Rect2 = n.rect
	var top := rect.position.y + scroll
	var want := scroll
	if top - 40.0 < rr.position.y + scroll:
		want = top - rr.position.y - 50.0
	elif top + rect.size.y > rr.end.y + scroll:
		want = top + rect.size.y - rr.end.y + 8.0
	_set_scroll(want)

func _set_scroll(v: float) -> void:
	var mx := maxf(0.0, content_h() - rows_rect().size.y)
	v = clampf(v, 0.0, mx)
	if not is_equal_approx(v, scroll):
		scroll = v
		var c := cursor.duplicate()
		build_nodes()
		cursor = c

func scroll_by(dy: float) -> void:
	_set_scroll(scroll + dy)

func select() -> void:
	if _eaten():
		return
	var zone := str(cursor.get("zone", ""))
	match zone:
		"keep":
			finish_keep(cursor.key == "keep")
		"leave":
			finish_leave(str(cursor.key))
		"foot":
			match str(cursor.key):
				"reset": reset_page()
				"apply": apply_staged()
				"resume": if menu: ask_leave(menu.close)
				"quit": if menu: ask_leave(menu.save_quit)
		"cat":
			set_page(str(cursor.key))
		"rows":
			var r := cursor_row()
			match r.get("kind"):
				"choice", "toggle":
					step(r, 1)
				"bind":
					start_listen(str(r.action), str(cursor.key).ends_with("|pad"))

## X / Backspace: Apply (while window values wait for it).
func quick() -> void:
	if _eaten() or boxed():
		return
	if has_pending():
		apply_staged()

## B: ends a listen, answers the keep box with "go back" or the leave box with "Keep editing" first.
func back() -> bool:
	if not listening.is_empty():
		listening = {}
		queue_redraw()
		return true
	if keep_left > 0.0:
		finish_keep(false)
		return true
	if leave_prompt:
		finish_leave("stay")
		return true
	return false

func modal() -> bool:
	return not listening.is_empty() or boxed()

func tick(delta: float) -> void:
	if keep_left > 0.0:
		keep_left -= delta
		if keep_left <= 0.0:
			keep_left = 0.001
			finish_keep(false)
	if Input.is_action_just_pressed("inv_use") and not _eaten() and not boxed():
		reset_page()

func hints() -> Array:
	if not listening.is_empty():
		return []
	if keep_left > 0.0:
		return [["inv_select", GameData.text("set_keep")]]
	if leave_prompt:
		return [["inv_select", GameData.text("hint_choose")]]
	var r := cursor_row()
	var out: Array = []
	match r.get("kind", ""):
		"choice", "toggle", "slider":
			out.append([["inv_left", "inv_right"], GameData.text("hint_change")])
		"bind":
			out.append(["inv_select", GameData.text("hint_rebind")])
	if has_pending():
		out.append(["inv_quick", GameData.text("hint_apply")])
	out.append([["inv_prev_panel", "inv_next_panel"], GameData.text("hint_pages")])
	out.append(["inv_use", GameData.text("hint_reset_page")])
	return out

## Mouse: a click on a value's left half steps it back, on its right half (or the label) on; sliders follow the
## pointer while held.
func _gui_input(event: InputEvent) -> void:
	if not listening.is_empty():
		accept_event()
		return
	if event is InputEventMouseMotion and _dragging:
		var r := cursor_row()
		if r.get("kind") == "slider":
			_slide_to(r, (event as InputEventMouseMotion).position)
		accept_event()
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_dragging = false
	super._gui_input(event)

func click(p: Vector2, button: int) -> bool:
	if button != MOUSE_BUTTON_LEFT:
		return false
	var n := node_at(p)
	if n.is_empty() or n.zone != "rows":
		return false
	set_cursor(n.zone, n.key)
	var r: Dictionary = n.row
	var rect: Rect2 = n.rect
	match r.kind:
		"slider":
			_dragging = true
			_slide_to(r, p)
		"choice", "toggle":
			var vr := value_rect(rect)
			step(r, -1 if (vr.has_point(p) and p.x < vr.get_center().x) else 1)
		"bind":
			start_listen(str(r.action), str(n.key).ends_with("|pad"))
	return true

func value_rect(rect: Rect2) -> Rect2:
	var x := rect.position.x + rect.size.x * 0.5
	return Rect2(x, rect.position.y, rect.end.x - x - 16.0, rect.size.y)

func _bar_rect(rect: Rect2) -> Rect2:
	var vr := value_rect(rect)
	return Rect2(vr.position.x + 8, vr.get_center().y - 5, vr.size.x - 96, 10)

func _slide_to(r: Dictionary, p: Vector2) -> void:
	var n := node({"zone": "rows", "key": r.id})
	if n.is_empty():
		return
	var bar := _bar_rect(n.rect)
	var k := clampf((p.x - bar.position.x) / bar.size.x, 0.0, 1.0)
	var v := snappedf(lerpf(float(r.min), float(r.max), k), float(r.step))
	if not is_equal_approx(v, float(value(r))):
		set_value(r, _typed(r, v))

# --- Drawing ------------------------------------------------------------------------------------------------------

func _draw() -> void:
	var fs := UiSkin.fs(20)
	# Pages.
	UiSkin.draw_header(self, Vector2(8, 44), GameData.text("set_title"), UiSkin.fs(30))
	if pad():
		var gx := 8.0
		gx += UiSkin.draw_glyph(self, Vector2(gx, 56), Bindings.label("inv_prev_panel", true), 22) + 6
		UiSkin.draw_glyph(self, Vector2(gx, 56), Bindings.label("inv_next_panel", true), 22)
	for i in PAGES.size():
		var r := cat_rect(i)
		var on := PAGES[i] == page
		draw_style_box(UiSkin.box("chip_primary" if on else "chip"), r)
		UiSkin.draw_text(self, Vector2(r.position.x + 22, r.get_center().y + fs * 0.36), GameData.text("set_page_" + PAGES[i]), UiSkin.HEAD if on else UiSkin.TEXT, fs)
		if str(cursor.get("zone")) == "cat" and cursor.key == PAGES[i]:
			UiSkin.draw_focus(self, r)
	# Rows.
	var rr := rows_rect()
	draw_style_box(UiSkin.box("panel_inset"), rr.grow(8))
	var lay := _layout()
	var cur := cursor_row()
	for i in rows.size():
		var r: Dictionary = rows[i]
		var rect: Rect2 = lay[i]
		rect.position.y -= scroll
		if rect.end.y < rr.position.y or rect.position.y > rr.end.y:
			continue
		if rect.position.y < rr.position.y - 1.0 or rect.end.y > rr.end.y + 1.0:
			continue                     # rows half out of the list are not drawn (no clipping inside one control)
		if r.kind == "head":
			UiSkin.draw_header(self, Vector2(rect.position.x + 12, rect.end.y - 12), GameData.text(r.text), UiSkin.fs(22), UiSkin.COLD)
			if r.text == "set_h_bindings":
				var cells := bind_cells(rect)
				UiSkin.draw_text(self, Vector2(cells[0].position.x + 8, rect.end.y - 12), GameData.text("set_bind_cols"), UiSkin.DIM, UiSkin.fs(16))
			continue
		_draw_row(r, rect, fs, not cur.is_empty() and cur.id == r.id)
	if content_h() > rr.size.y:
		var k := rr.size.y / content_h()
		var th := rr.size.y * k
		var ty := rr.position.y + (rr.size.y - th) * (scroll / maxf(1.0, content_h() - rr.size.y))
		draw_rect(Rect2(rr.end.x + 2, ty, 4, th), Color(UiSkin.DIM, 0.6))
	# Footer.
	var fk := foot_keys()
	for i in fk.size():
		var fr := foot_rect(i)
		var t := GameData.text(FOOT_TEXT[fk[i]])
		var cfs := _fit(t, fs, fr.size.x - 20.0)
		if fk[i] == "apply" and not has_pending():
			draw_style_box(UiSkin.box("chip"), fr)       # nothing to apply: the chip is there, dimmed
			UiSkin.draw_text(self, Vector2(fr.get_center().x - UiSkin.text_width(t, cfs) * 0.5, fr.get_center().y + cfs * 0.36), t, UiSkin.DIM, cfs)
		else:
			UiSkin.draw_chip(self, fr, t, fk[i] == "apply", cfs)
		if str(cursor.get("zone")) == "foot" and cursor.key == fk[i]:
			UiSkin.draw_focus(self, fr)
	# The side panel.
	var dr := desc_rect()
	UiSkin.draw_panel(self, dr, true)
	if not cur.is_empty():
		UiSkin.draw_header(self, dr.position + Vector2(28, 56), label_of(cur), UiSkin.fs(26))
		var font := UiSkin.font()
		draw_multiline_string(font, dr.position + Vector2(28, 100), desc_of(cur), HORIZONTAL_ALIGNMENT_LEFT, dr.size.x - 56, UiSkin.fs(18), -1, UiSkin.TEXT)
		if cur.get("session", false):
			UiSkin.draw_text(self, Vector2(dr.position.x + 28, dr.end.y - 40), GameData.text("set_h_debug"), UiSkin.DIM, UiSkin.fs(16))
	if page == "video":
		var info := "%s  ·  %d fps" % [Settings.describe_window(), int(Engine.get_frames_per_second())]
		UiSkin.draw_text(self, Vector2(dr.position.x + 28, dr.end.y - 40), info, UiSkin.DIM, UiSkin.fs(16))
		if has_pending():
			UiSkin.draw_text(self, Vector2(dr.position.x + 28, dr.end.y - 72), GameData.text("set_pending"), UiSkin.FOCUS, UiSkin.fs(18), dr.size.x - 56)
	if keep_left > 0.0:
		_draw_keep(fs)
	elif leave_prompt:
		_draw_leave(fs)

func _draw_row(r: Dictionary, rect: Rect2, fs: int, focused: bool) -> void:
	if focused:
		draw_rect(rect, Color(UiSkin.FOCUS, 0.08))
	var ty := rect.get_center().y + fs * 0.36
	UiSkin.draw_text(self, Vector2(rect.position.x + 16, ty), label_of(r), UiSkin.HEAD if focused else UiSkin.TEXT, fs)
	match r.kind:
		"choice", "toggle":
			var vr := value_rect(rect)
			var t := value_text(r, value(r)) if _index(r) >= 0 or r.id == "gameplay/crowd" else GameData.text("setv_custom")
			var tw := UiSkin.text_width(t, fs)
			var is_staged: bool = r.get("keep", false) and staged.has(_sk(str(r.id))[1])
			UiSkin.draw_text(self, Vector2(vr.get_center().x - tw * 0.5, ty), t, UiSkin.FOCUS if is_staged else UiSkin.HEAD, fs)
			if is_staged:                    # not applied yet: a mark before the label
				draw_circle(Vector2(rect.position.x + 6, rect.get_center().y), 3.5, UiSkin.FOCUS)
			var ac := UiSkin.FOCUS if focused else UiSkin.DIM
			_arrow(Vector2(vr.position.x + 14, rect.get_center().y), -1, ac)
			_arrow(Vector2(vr.end.x - 14, rect.get_center().y), 1, ac)
			if focused:
				UiSkin.draw_focus(self, rect)
		"slider":
			var bar := _bar_rect(rect)
			var k := inverse_lerp(float(r.min), float(r.max), float(value(r)))
			draw_rect(bar, UiSkin.INSET)
			draw_rect(Rect2(bar.position, Vector2(bar.size.x * k, bar.size.y)), UiSkin.PRIMARY)
			draw_rect(bar, UiSkin.IRON, false, 1.5)
			draw_circle(Vector2(bar.position.x + bar.size.x * k, bar.get_center().y), 9.0, UiSkin.HEAD if focused else UiSkin.TEXT)
			var t := value_text(r, value(r))
			UiSkin.draw_text(self, Vector2(bar.end.x + 18, ty), t, UiSkin.HEAD, fs)
			if focused:
				UiSkin.draw_focus(self, rect)
		"bind":
			var cells := bind_cells(rect)
			for side in 2:
				var pad_side := side == 1
				var c: Rect2 = cells[side]
				var usable: bool = r.pad if pad_side else r.kbm
				draw_rect(c, Color(UiSkin.INSET, 0.9 if usable else 0.4))
				draw_rect(c, Color(UiSkin.IRON, 1.0 if usable else 0.4), false, 1.0)
				var is_cur := focused and str(cursor.key).ends_with("|pad" if pad_side else "|kbm")
				if not usable:
					continue
				if not listening.is_empty() and listening.action == r.action and bool(listening.pad) == pad_side:
					var lt := GameData.text("set_listening_pad" if pad_side else "set_listening_kbm")
					UiSkin.draw_text(self, Vector2(c.position.x + 10, c.get_center().y + UiSkin.fs(15) * 0.36), lt, UiSkin.FOCUS, UiSkin.fs(15), c.size.x - 16)
				else:
					var g := Bindings.label(str(r.action), pad_side)
					if g == "":
						UiSkin.draw_text(self, Vector2(c.position.x + 14, ty), GameData.text("set_unbound"), UiSkin.DIM, fs)
					else:
						UiSkin.draw_glyph(self, Vector2(c.position.x + 10, c.get_center().y - 15), g, 30)
				if is_cur:
					UiSkin.draw_focus(self, c)

## The font size at most `fs` that fits `t` in `w` (a long label at 150% text).
func _fit(t: String, fs: int, w: float) -> int:
	var tw := UiSkin.text_width(t, fs)
	return fs if tw <= w else maxi(10, int(floor(fs * w / tw)))

func _arrow(c: Vector2, dir: int, col: Color) -> void:
	var s := 7.0
	draw_colored_polygon(PackedVector2Array([c + Vector2(dir * s, 0), c + Vector2(-dir * s, -s), c + Vector2(-dir * s, s)]), col)

func _draw_keep(fs: int) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.55))
	var b := _keep_box()
	draw_rect(b.grow(-6), UiSkin.PANEL)
	UiSkin.draw_panel(self, b, true)
	UiSkin.draw_header(self, b.position + Vector2(40, 60), GameData.text("set_keep_title"), UiSkin.fs(26))
	UiSkin.draw_text(self, b.position + Vector2(40, 104), GameData.text("set_keep_body") % int(ceil(keep_left)), UiSkin.TEXT, fs)
	for i in 2:
		var r := _keep_chip(i)
		UiSkin.draw_chip(self, r, GameData.text(["set_keep", "set_revert"][i]), i == 0, fs)
		if str(cursor.get("zone")) == "keep" and cursor.key == ["keep", "revert"][i]:
			UiSkin.draw_focus(self, r)

func _draw_leave(fs: int) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.55))
	var b := _keep_box()
	draw_rect(b.grow(-6), UiSkin.PANEL)
	UiSkin.draw_panel(self, b, true)
	UiSkin.draw_header(self, b.position + Vector2(40, 60), GameData.text("set_leave_title"), UiSkin.fs(26))
	UiSkin.draw_text(self, b.position + Vector2(40, 104), GameData.text("set_leave_body"), UiSkin.TEXT, fs, b.size.x - 80.0)
	for i in LEAVE_KEYS.size():
		var r := _keep_chip(i, LEAVE_KEYS.size())
		var t := GameData.text("set_" + LEAVE_KEYS[i])
		UiSkin.draw_chip(self, r, t, i == 0, _fit(t, fs, r.size.x - 16.0))
		if str(cursor.get("zone")) == "leave" and cursor.key == LEAVE_KEYS[i]:
			UiSkin.draw_focus(self, r)
