class_name GameMenu
extends CanvasLayer
## The pause menu (Start / Esc; C opens the character sheet, K the skill tree): Character (stats with +
## buttons, life, Warmth, Defence, damage per skill), Skills (the three tabs; every point is placed by
## hand, no hints), Options. Works on a gamepad: d-pad or stick moves focus, A presses, LB/RB switch tabs,
## B or Start closes. The game is paused while it is open.

var world: GameWorld
var tabs: TabContainer
var _char_box: VBoxContainer
var _skill_box: HBoxContainer
var _opt_box: VBoxContainer
var _stat_rows := {}
var _skill_buttons := {}
var _summary: Label
var _skill_points: Label
var _crowd_button: Button

func bind(w: GameWorld) -> void:
	world = w

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(1100, 640)
	panel.position = Vector2(-550, -320)
	add_child(panel)
	var col := VBoxContainer.new()
	panel.add_child(col)
	tabs = TabContainer.new()
	tabs.custom_minimum_size = Vector2(1080, 560)
	col.add_child(tabs)
	_char_box = VBoxContainer.new()
	_char_box.name = GameData.text("menu_character")
	tabs.add_child(_char_box)
	var skills_root := VBoxContainer.new()
	skills_root.name = GameData.text("menu_skills")
	tabs.add_child(skills_root)
	_skill_points = Label.new()
	skills_root.add_child(_skill_points)
	_skill_box = HBoxContainer.new()
	_skill_box.add_theme_constant_override("separation", 24)
	skills_root.add_child(_skill_box)
	_opt_box = VBoxContainer.new()
	_opt_box.name = GameData.text("menu_options")
	tabs.add_child(_opt_box)
	var row := HBoxContainer.new()
	col.add_child(row)
	var resume := Button.new()
	resume.text = GameData.text("menu_resume")
	resume.pressed.connect(close)
	row.add_child(resume)
	var quit := Button.new()
	quit.text = GameData.text("menu_save_quit")
	quit.pressed.connect(_save_quit)
	row.add_child(quit)
	_build_character()
	_build_skills()
	_build_options()

func _build_character() -> void:
	_summary = Label.new()
	_char_box.add_child(_summary)
	for stat: String in ["strength", "agility", "vitality", "spirit"]:
		var r := HBoxContainer.new()
		var l := Label.new()
		l.custom_minimum_size = Vector2(260, 0)
		r.add_child(l)
		var b := Button.new()
		b.text = " + "
		b.pressed.connect(func() -> void: _place_stat(stat))
		r.add_child(b)
		_char_box.add_child(r)
		_stat_rows[stat] = [l, b]

func _build_skills() -> void:
	for tab: Dictionary in GameData.tabs():
		var c := VBoxContainer.new()
		c.custom_minimum_size = Vector2(330, 0)
		var title := Label.new()
		title.text = GameData.text("tab_" + str(tab.id))
		title.add_theme_font_size_override("font_size", 22)
		c.add_child(title)
		for id: String in tab.skills:
			var b := Button.new()
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.custom_minimum_size = Vector2(320, 56)
			b.pressed.connect(func() -> void: _place_skill(id))
			c.add_child(b)
			_skill_buttons[id] = b
		_skill_box.add_child(c)

func _build_options() -> void:
	var opts := [
		["opt_damage_numbers", "damage_numbers"], ["opt_hit_stop", "hit_stop"],
		["opt_lock_jump", "lock_jump_on_kill"], ["opt_thrall_spike", "thrall_debug_full"],
	]
	for o: Array in opts:
		var cb := CheckButton.new()
		cb.text = GameData.text(o[0])
		var prop: String = o[1]
		cb.button_pressed = bool(Tuning.get(prop))
		cb.toggled.connect(func(on: bool) -> void: Tuning.set(prop, on))
		_opt_box.add_child(cb)
	_crowd_button = Button.new()
	_crowd_button.pressed.connect(func() -> void:
		world.crowd.next_preset()
		_refresh())
	_opt_box.add_child(_crowd_button)

func open(tab := 0) -> void:
	visible = true
	tabs.current_tab = tab
	get_tree().paused = true
	_refresh()
	_focus_first()

func close() -> void:
	visible = false
	get_tree().paused = false
	if world:
		world.player.skills.block_held()
		world.save_game()

func is_open() -> bool:
	return visible

func _save_quit() -> void:
	close()
	get_tree().quit()

func _focus_first() -> void:
	var page := tabs.get_current_tab_control()
	for n in page.find_children("*", "BaseButton", true, false):
		if (n as BaseButton).visible and not (n as BaseButton).disabled:
			(n as BaseButton).grab_focus()
			return

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		if event.is_action_pressed("pause"):
			open(0)
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("character"):
			open(0)
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("skills_menu"):
			open(1)
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton and event.pressed and (event.button_index == JOY_BUTTON_LEFT_SHOULDER or event.button_index == JOY_BUTTON_RIGHT_SHOULDER):
		var step := -1 if event.button_index == JOY_BUTTON_LEFT_SHOULDER else 1
		tabs.current_tab = wrapi(tabs.current_tab + step, 0, tabs.get_tab_count())
		_focus_first()
		get_viewport().set_input_as_handled()

func _place_stat(stat: String) -> void:
	if world.player.state.place_stat(stat):
		_refresh()

func _place_skill(id: String) -> void:
	if world.player.state.place_skill(id):
		_refresh()

func _refresh() -> void:
	if world == null:
		return
	var p := world.player
	var st := p.state
	var ba := GameData.basic_attack()
	var lb := GameData.skill("leech_bolt")
	var cs := GameData.skill("clot_shards")
	var w: Array = ba.weapon
	var lines: Array[String] = []
	lines.append("%s, level %d    XP %d / %d    Gold %d" % [GameData.text("class_leechwright"), st.level, st.xp, Rules.xp_for_level(st.level + 1), st.gold])
	lines.append("Life %d    %s %d (regains 2%% a second)    Defence %d" % [int(p.max_life()), GameData.text("resource_warmth"), int(p.max_warmth()), int(st.defence())])
	lines.append("%s (%s): %.1f-%.1f" % [GameData.skill_name("basic_attack"), GameData.text("weapon_gutting_lancet"),
		Rules.attack_hit(float(w[0]), int(st.stats.strength)), Rules.attack_hit(float(w[1]), int(st.stats.strength))])
	lines.append("%s: %.1f-%.1f Blood" % [GameData.skill_name("leech_bolt"), Rules.spell_hit(float(lb.damage[0]), float(lb.per_rank), st.rank("leech_bolt")),
		Rules.spell_hit(float(lb.damage[1]), float(lb.per_rank), st.rank("leech_bolt"))])
	if st.rank("clot_shards") > 0:
		lines.append("%s: %.1f-%.1f physical per shard" % [GameData.skill_name("clot_shards"), Rules.spell_hit(float(cs.damage[0]), float(cs.per_rank), st.rank("clot_shards")),
			Rules.spell_hit(float(cs.damage[1]), float(cs.per_rank), st.rank("clot_shards"))])
	lines.append(GameData.text("menu_points") % st.stat_points)
	_summary.text = "\n".join(lines)
	for stat: String in _stat_rows:
		var r: Array = _stat_rows[stat]
		(r[0] as Label).text = "%s  %d" % [GameData.text("stat_" + stat), int(st.stats[stat])]
		(r[1] as Button).disabled = st.stat_points <= 0
	_skill_points.text = GameData.text("menu_points") % st.skill_points
	for id: String in _skill_buttons:
		var b: Button = _skill_buttons[id]
		var s := GameData.skill(id)
		var gate := int(s.get("gate", 1))
		if not s.get("in_m1a", false):
			b.text = "%s  (level %d)\n%s" % [GameData.skill_name(id), gate, GameData.text("desc_later")]
			b.disabled = true
			continue
		b.text = "%s  %d / 20\n%s" % [GameData.skill_name(id), st.rank(id), GameData.text("desc_" + id)]
		b.disabled = not st.can_place_skill(id)
	_crowd_button.text = "%s: %s" % [GameData.text("opt_crowd"), world.crowd.describe()]
