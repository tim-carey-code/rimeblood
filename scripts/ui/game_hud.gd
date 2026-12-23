class_name GameHud
extends CanvasLayer
## The grey-box HUD, built in code: life and Warmth, XP and level, the skill bar with its buttons for the
## device in use, the 1-row belt, dodge charges, gold and Thralls, the locked target's (or nearby elite's)
## name and life bar, messages, and the F3 performance overlay.

const RED := Color(0.62, 0.08, 0.1)
const AMBER := Color(0.95, 0.55, 0.18)
const GOLD := Color(1.0, 0.82, 0.35)
const BLUE := Color(0.55, 0.7, 1.0)
const PANEL := Color(0.05, 0.06, 0.09, 0.82)
## The six slots (basic, core, 1-4): the action each one uses on a gamepad and on keyboard and mouse; the
## shown button comes from the InputMap (Bindings) and the skill from the hero's slot assignment.
const SLOT_KEYS := [["basic_attack", "move_click"], ["skill_1", "skill_1"], ["skill_2", "skill_2"], ["skill_3", "skill_3"], ["skill_4", "skill_4"], ["skill_5", "skill_5"]]

var world: GameWorld
var life_bar: ProgressBar
var life_text: Label
var warmth_bar: ProgressBar
var warmth_text: Label
var xp_bar: ProgressBar
var level_text: Label
var info_text: Label
var target_box: Control
var target_name: Label
var target_bar: ProgressBar
var lock_marker: Label
var message_label: Label
var overlay: Label
var points_badge: Label
var _slots: Array = []   ## per slot: [Panel, Label name, Label key, Label cd]
var _belt: Array = []     ## [Panel, Label]
var _dodge_label: Label
var _msg_t := 0.0
var _overlay_t := 0.0

func bind(w: GameWorld) -> void:
	world = w

var root: Control
var ui_scale := 1.0      ## Options > Interface > HUD size (Settings "interface/hud_scale")

func _ready() -> void:
	layer = 5
	root = Control.new()
	root.name = "Root"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	get_viewport().size_changed.connect(_fit_scale)
	var settings := get_node_or_null("/root/Settings")
	if settings:
		settings.changed.connect(func(section: String, key: String) -> void:
			if section == "interface" and key == "hud_scale":
				set_ui_scale(float(settings.get_value("interface", "hud_scale"))))
		ui_scale = float(settings.get_value("interface", "hud_scale"))
	_fit_scale.call_deferred()
	# Life (bottom left) and Warmth (bottom right).
	life_bar = _bar(root, RED, Vector2(24, -84), Vector2(360, 30), Control.PRESET_BOTTOM_LEFT)
	life_text = _label(life_bar, "", 18, Vector2(10, 2))
	warmth_bar = _bar(root, AMBER, Vector2(-384, -84), Vector2(360, 30), Control.PRESET_BOTTOM_RIGHT)
	warmth_text = _label(warmth_bar, "", 18, Vector2(10, 2))
	# XP along the bottom edge.
	xp_bar = _bar(root, Color(0.75, 0.7, 0.45), Vector2(24, -22), Vector2(0, 10), Control.PRESET_BOTTOM_WIDE)
	xp_bar.offset_right = -24
	level_text = _label(root, "", 20, Vector2(24, -50))
	level_text.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	level_text.position = Vector2(24, -52)
	_dodge_label = _label(root, "", 18, Vector2(-384, -52))
	_dodge_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_dodge_label.position = Vector2(-384, -52)
	# Skill bar and belt (bottom centre).
	var bar := HBoxContainer.new()
	bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bar.position = Vector2(-470, -112)
	bar.add_theme_constant_override("separation", 6)
	root.add_child(bar)
	for i in 4:
		var p := _slot_panel(bar, Vector2(56, 74))
		var l := _label(p, "", 14, Vector2(4, 4))
		_belt.append([p, l])
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(18, 1)
	bar.add_child(gap)
	for i in SLOT_KEYS.size():
		var p := _slot_panel(bar, Vector2(108, 74))
		var name := _label(p, "", 14, Vector2(6, 22))
		name.custom_minimum_size = Vector2(100, 0)
		name.autowrap_mode = TextServer.AUTOWRAP_WORD
		var key := _label(p, "", 16, Vector2(6, 2))
		key.add_theme_color_override("font_color", GOLD)
		var cd := _label(p, "", 14, Vector2(6, 52))
		_slots.append([p, name, key, cd])
	# Top: gold, Thralls, points; the target's name and life.
	info_text = _label(root, "", 18, Vector2(24, 16))
	points_badge = _label(root, "", 20, Vector2(24, 44))
	points_badge.add_theme_color_override("font_color", GOLD)
	target_box = Control.new()
	target_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	target_box.position = Vector2(-260, 16)
	target_box.size = Vector2(520, 60)
	target_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(target_box)
	target_name = _label(target_box, "", 22, Vector2(0, 0))
	target_name.size = Vector2(520, 30)
	target_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	target_bar = _bar(target_box, RED, Vector2(0, 32), Vector2(520, 16), Control.PRESET_TOP_LEFT)
	lock_marker = _label(root, "▼", 26, Vector2.ZERO)
	lock_marker.add_theme_color_override("font_color", GOLD)
	lock_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lock_marker.hide()
	# Messages (centre) and the F3 overlay (top right).
	message_label = _label(root, "", 30, Vector2(-500, -260))
	message_label.set_anchors_preset(Control.PRESET_CENTER)
	message_label.position = Vector2(-500, -240)
	message_label.size = Vector2(1000, 40)
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay = _label(root, "", 16, Vector2(-420, 16))
	overlay.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	overlay.position = Vector2(-420, 16)
	overlay.visible = false

func _bar(parent: Control, color: Color, pos: Vector2, size: Vector2, preset: int) -> ProgressBar:
	var b := ProgressBar.new()
	b.set_anchors_preset(preset)
	if preset != Control.PRESET_BOTTOM_WIDE:
		b.position = pos
		b.size = size
	b.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.03, 0.03, 0.05, 0.85)
	bg.border_color = Color(0.3, 0.32, 0.38)
	bg.set_border_width_all(1)
	b.add_theme_stylebox_override("fill", fill)
	b.add_theme_stylebox_override("background", bg)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(b)
	if preset == Control.PRESET_BOTTOM_WIDE:
		b.offset_left = pos.x
		b.offset_top = pos.y
		b.offset_bottom = pos.y + size.y
	return b

func _label(parent: Control, text: String, size: int, pos: Vector2) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 5)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func _slot_panel(parent: Control, size: Vector2) -> Panel:
	var p := Panel.new()
	p.custom_minimum_size = size
	var sb := StyleBoxFlat.new()
	sb.bg_color = PANEL
	sb.border_color = Color(0.35, 0.33, 0.36)
	sb.set_border_width_all(1)
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p

func show_message(text: String, time := 2.5) -> void:
	message_label.text = text
	message_label.modulate.a = 1.0
	_msg_t = time

func toggle_overlay() -> void:
	overlay.visible = not overlay.visible
	_place_overlay()

## The F3 overlay sits under Video > Show frame rate's counter when that is on (they share the top right).
func _place_overlay() -> void:
	var fps: Node = Settings.fps
	var below := float(fps.call("bottom")) if fps and fps.has_method("bottom") else 0.0
	overlay.position.y = 16.0 if below <= 0.0 else below + 8.0

func _process(delta: float) -> void:
	if world == null or world.player == null:
		return
	var p := world.player
	var st := p.state
	var pad := p.device == Player.Device.PAD
	life_bar.max_value = p.max_life()
	life_bar.value = p.life
	life_text.text = "Life %d / %d" % [ceili(p.life), int(p.max_life())]
	warmth_bar.max_value = p.max_warmth()
	warmth_bar.value = p.warmth
	# The leech arriving: the Warmth bar glows briefly (the feel pass).
	var pulse: float = world.feel.pulse_t / 0.18 if world.feel else 0.0
	warmth_bar.modulate = Color(1, 1, 1).lerp(Color(1.8, 1.25, 1.1), clampf(pulse, 0.0, 1.0))
	warmth_text.text = "%s %d / %d" % [GameData.text("resource_warmth"), int(p.warmth), int(p.max_warmth())]
	var lo := Rules.xp_for_level(st.level)
	var hi := Rules.xp_for_level(st.level + 1)
	xp_bar.min_value = lo
	xp_bar.max_value = hi
	xp_bar.value = st.xp
	level_text.text = "%s  level %d   XP %d / %d" % [GameData.text("class_leechwright"), st.level, st.xp, hi]
	_dodge_label.text = "%s (%s) %s%s" % [GameData.text("skill_dodge"), Bindings.label("dodge", pad), "● ".repeat(p.dodge_charges), "○ ".repeat(maxi(0, p.max_dodge_charges() - p.dodge_charges))]
	info_text.text = "Gold %d   Thralls %d   Kills to next potion %d" % [st.gold, world.crowd.thrall_count(),
			Tuning.refill_every_kills - st.kills % Tuning.refill_every_kills]
	if world.ticks_play_clock():
		info_text.text += "   " + GameData.text("hud_play_time") % PlayLog.clock_text(st.play.play_s)
	var pts := ""
	if st.stat_points > 0 or st.skill_points > 0:
		pts = "Points to place: %d stat, %d skill (Start / C / K)" % [st.stat_points, st.skill_points]
	points_badge.text = pts
	for i in _slots.size():
		var s: Array = _slots[i]
		var id: String = st.slots[i]
		(s[1] as Label).text = GameData.skill_name(id) if id != "" else ""
		(s[2] as Label).text = Bindings.label(SLOT_KEYS[i][0 if pad else 1], pad)
		var usable: bool = id != "" and p.skills.can_use(id)
		var cd := p.skills.cooldown_left(id) if id != "" else 0.0
		var short: bool = usable and p.warmth < p.skills.cost(id) if id != "basic_attack" and id != "" else false
		(s[0] as Panel).modulate = Color(1, 1, 1) if usable and not short else Color(0.45, 0.45, 0.5)
		var extra := ""
		if id != "" and id != "basic_attack":
			extra = "r%d" % p.skills.rank(id) if usable else "no rank"
			if usable and p.skills.cost(id) > 0.0:
				extra += "  %d" % int(p.skills.cost(id))
		(s[3] as Label).text = extra + ("  %.1f" % cd if cd > 0.05 else "")
	var next := st.next_potion_slot()
	var drink_key := Bindings.label("drink", pad)
	for i in _belt.size():
		# A column shows its bottom potion; a second row (a belt) shows as "+1".
		var kind := ""
		var extra := 0
		var first := -1
		for row in st.belt_rows():
			var j := row * 4 + i
			if j < st.belt.size() and st.belt[j] != "":
				if kind == "":
					kind = st.belt[j]
					first = j
				else:
					extra += 1
		var panel: Panel = _belt[i][0]
		var lab: Label = _belt[i][1]
		var shown: String = {"blood": "Blood", "warmth": "Warmth", "fireside_plain": "Fireside", "fireside_full": "Fireside+"}.get(kind, "")
		lab.text = "%s\n%s%s" % [drink_key if first == next and first >= 0 else "", shown, (" +%d" % extra) if extra > 0 else ""]
		panel.self_modulate = RED.lightened(0.2) if kind == "blood" else (AMBER if kind == "warmth" else (Color(0.85, 0.8, 0.7) if kind != "" else Color(0.5, 0.5, 0.55)))
	_update_target(p)
	if _msg_t > 0.0:
		_msg_t -= delta
		message_label.modulate.a = clampf(_msg_t / 0.5, 0.0, 1.0)
	_overlay_t -= delta
	if overlay.visible and _overlay_t <= 0.0:
		_overlay_t = 0.25
		_place_overlay()
		var c := world.crowd
		overlay.text = "%d fps   %.1f ms\n%d enemies: %d skinned, %d far (VAT)\n%d Thralls, %d corpses\ncrowd: %s\nF2 crowd mode  F3 hide  F4 minion spike  F6 numbers  wheel zoom  V close view" % [
			Engine.get_frames_per_second(), 1000.0 / maxf(1.0, Engine.get_frames_per_second()),
			c.enemies.size(), c.skinned_count, c.vat_count, c.allies.size(), c.corpses.count(), c.describe()]

## The locked target, else the nearest elite within 25 m that is hunting (the unique's bar).
func _update_target(p: Player) -> void:
	var t: Enemy = p.lock_target if is_instance_valid(p.lock_target) and p.lock_target.alive else null
	_update_lock_marker(t)
	if t == null:
		var best_d := 25.0 * 25.0
		for e in world.crowd.enemies:
			if is_instance_valid(e) and e.is_elite() and e.aggro:
				var d := e.global_position.distance_squared_to(p.global_position)
				if d < best_d:
					best_d = d
					t = e
	target_box.visible = t != null
	if t == null:
		return
	var nm := t.display_name if t.display_name != "" else t.def.shown_name()
	if t.variant == "champion":
		nm = "%s %s" % [GameData.text("variant_champion"), nm]
	var aff: Array[String] = []
	for a in t.affixes:
		aff.append(GameData.text("affix_" + a))
	target_name.text = nm + ("  (%s)" % ", ".join(aff) if aff.size() > 0 else "") + ("  [locked]" if t == p.lock_target else "")
	var col := GOLD if t.variant == "unique" else (BLUE if t.variant == "champion" else Color(0.9, 0.9, 0.9))
	if t.variant == "boss":
		col = Color(1.0, 0.45, 0.35)          # M4b: a boss's name and bar (the Sledge-Hound) whenever it hunts within 25 m
	target_name.add_theme_color_override("font_color", col)
	target_bar.max_value = t.max_health
	target_bar.value = t.health

## Project the actual locked enemy, not the nearby elite shown as a fallback in the health bar.
func _update_lock_marker(target: Enemy) -> void:
	lock_marker.hide()
	var camera := get_viewport().get_camera_3d()
	if target == null or camera == null:
		return
	var at := target.get_global_transform_interpolated().origin + Vector3.UP * (maxf(1.7, target.radius() * 2.0 + 0.2) + 0.45)
	if camera.is_position_behind(at):
		return
	var screen := camera.unproject_position(at)
	if not get_viewport().get_visible_rect().grow(-16.0).has_point(screen):
		return
	lock_marker.position = screen / ui_scale - Vector2(lock_marker.size.x * 0.5, lock_marker.size.y)
	lock_marker.show()

## The HUD's size: the layer scales by `s` and its root covers the visible rect at that scale, so every anchored part
## (the bars at the bottom corners, the skill bar in the middle) keeps its place and only grows or shrinks.
func set_ui_scale(s: float) -> void:
	ui_scale = clampf(s, 0.5, 2.0)
	_fit_scale()

func _fit_scale() -> void:
	if root == null:
		return
	scale = Vector2(ui_scale, ui_scale)
	var vis := get_viewport().get_visible_rect().size
	root.set_anchors_preset(Control.PRESET_TOP_LEFT)
	root.position = Vector2.ZERO
	root.size = vis / ui_scale
