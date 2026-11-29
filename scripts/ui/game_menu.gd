class_name GameMenu
extends CanvasLayer
## The menu (Start / Esc; I the inventory, C the character sheet, K the skills): Inventory (the paper doll,
## backpack and a side panel: Hearth-Pot, stash or the smith; scripts/ui/inventory_view.gd), Character (stats
## with + buttons, life, Warmth, Defence, damage per skill), Skills (the six skill slots, then the three tabs;
## every point is placed by hand, no hints), Options. Works on a gamepad: LB / RB switch tabs, d-pad or stick
## moves, A presses, B (or Start) closes. The inventory does not pause the game (plan §4.1); the other tabs do.
## While the menu is open it has the buttons: the hero does not act.

const TAB_INVENTORY := 0
const TAB_CHARACTER := 1
const TAB_SKILLS := 2
const TAB_OPTIONS := 3
const SLOT_NAMES: Array[String] = ["slot_name_basic", "slot_name_core", "slot_name_1", "slot_name_2", "slot_name_3", "slot_name_4"]

var world: GameWorld
var tabs: TabContainer
var inventory: InventoryView
var _shade: ColorRect
var _char_box: VBoxContainer
var _skill_box: HBoxContainer
var _opt_box: VBoxContainer
var _stat_rows := {}
var _skill_buttons := {}
var _slot_buttons: Array[Button] = []
var _chooser: VBoxContainer
var _chooser_title: Label
var _choosing := -1
var _slot_note: Label
var _summary: Label
var _skill_points: Label
var _crowd_button: Button
var _feel_button: CheckButton
var _whiteout_button: CheckButton
var _filter_button: Button
var _labels_button: Button
var last_message := ""

func bind(w: GameWorld) -> void:
	world = w
	if inventory:
		inventory.world = w
	_add_whiteout_toggle()

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_shade = ColorRect.new()
	_shade.color = Color(0, 0, 0, 0.55)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_shade.gui_input.connect(_on_shade_input)
	add_child(_shade)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(1680, 900)
	panel.position = Vector2(-840, -450)
	add_child(panel)
	var col := VBoxContainer.new()
	panel.add_child(col)
	tabs = TabContainer.new()
	tabs.custom_minimum_size = Vector2(1660, 830)
	tabs.get_tab_bar().focus_mode = Control.FOCUS_NONE
	tabs.tab_changed.connect(_on_tab_changed)
	col.add_child(tabs)
	inventory = InventoryView.new()
	inventory.name = GameData.text("menu_inventory")
	inventory.world = world
	inventory.message.connect(func(t: String) -> void: last_message = t)
	tabs.add_child(inventory)
	_char_box = VBoxContainer.new()
	_char_box.name = GameData.text("menu_character")
	tabs.add_child(_char_box)
	var skills_root := VBoxContainer.new()
	skills_root.name = GameData.text("menu_skills")
	tabs.add_child(skills_root)
	_build_slots(skills_root)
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

## The six skill slots (owner decision 2026-11-28): press a slot, then pick a learned skill for it (a skill
## already on another slot swaps). Not in combat.
func _build_slots(parent: Control) -> void:
	var title := Label.new()
	title.text = GameData.text("slots_title")
	title.add_theme_font_size_override("font_size", 20)
	parent.add_child(title)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 10)
	parent.add_child(bar)
	for i in CharacterState.SLOT_ACTIONS.size():
		var b := Button.new()
		b.custom_minimum_size = Vector2(250, 56)
		b.pressed.connect(func() -> void: open_chooser(i))
		bar.add_child(b)
		_slot_buttons.append(b)
	_chooser_title = Label.new()
	parent.add_child(_chooser_title)
	_chooser = VBoxContainer.new()
	_chooser.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_chooser.visible = false
	parent.add_child(_chooser)
	_slot_note = Label.new()
	_slot_note.add_theme_color_override("font_color", Color(1.0, 0.85, 0.5))
	parent.add_child(_slot_note)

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
		["opt_ai_icons", "ai_icons"],
	]
	for o: Array in opts:
		var cb := CheckButton.new()
		cb.text = GameData.text(o[0])
		var prop: String = o[1]
		cb.button_pressed = bool(Tuning.get(prop))
		cb.toggled.connect(func(on: bool) -> void: Tuning.set(prop, on))
		_opt_box.add_child(cb)
	var feel_cb := CheckButton.new()
	feel_cb.text = GameData.text("opt_combat_feel")
	feel_cb.button_pressed = Tuning.combat_feel
	feel_cb.toggled.connect(func(on: bool) -> void:
		if on != Tuning.combat_feel:
			world.set_combat_feel(on))
	_opt_box.add_child(feel_cb)
	_feel_button = feel_cb
	_add_whiteout_toggle()
	_filter_button = Button.new()
	_filter_button.pressed.connect(func() -> void:
		cycle_filter()
		_refresh())
	_opt_box.add_child(_filter_button)
	_labels_button = Button.new()
	_labels_button.pressed.connect(func() -> void:
		toggle_labels()
		_refresh())
	_opt_box.add_child(_labels_button)
	_crowd_button = Button.new()
	_crowd_button.pressed.connect(func() -> void:
		world.crowd.next_preset()
		_refresh())
	_opt_box.add_child(_crowd_button)

## The switches that F-keys can also flip (F9, F10) show the current state, even while the menu is closed.
func sync_switches() -> void:
	if _feel_button:
		_feel_button.set_pressed_no_signal(Tuning.combat_feel)
	if _whiteout_button:
		_whiteout_button.set_pressed_no_signal(Tuning.whiteout)

## M2's look test: the Whiteout's look on / off, in Options so the pad reaches it (F10 does the same). Only where
## the night look is on (the square). Added once the menu is both built and bound.
func _add_whiteout_toggle() -> void:
	if _whiteout_button or world == null or not world.night_look or _opt_box == null or _feel_button == null:
		return
	var wo := CheckButton.new()
	wo.name = "WhiteoutToggle"
	wo.text = GameData.text("opt_whiteout")
	wo.button_pressed = Tuning.whiteout
	wo.toggled.connect(func(on: bool) -> void:
		if world.look and on != Tuning.whiteout:
			world.look.set_whiteout(on))
	_opt_box.add_child(wo)
	_opt_box.move_child(wo, _feel_button.get_index() + 1)
	_whiteout_button = wo

# --- Open, close, tabs --------------------------------------------------------------------------

func open(tab := TAB_INVENTORY) -> void:
	if not visible and world:
		world.ui_sound("ui_open")
	visible = true
	if world:
		world.player.input_locked = true
	if tab == TAB_INVENTORY and not inventory.active:
		inventory.open("pot")
	tabs.current_tab = tab
	_on_tab_changed(tab)
	_refresh()

## Opens on the inventory with `panel` beside it ("pot", "stash" or "shop").
func open_inventory(panel := "pot") -> void:
	inventory.open(panel)
	inventory.active = true
	open(TAB_INVENTORY)

func close() -> void:
	if visible and world:
		world.ui_sound("ui_close")
	inventory.close()
	inventory.active = false
	close_chooser()
	visible = false
	get_tree().paused = false
	if world:
		world.player.input_locked = false
		world.player.skills.block_held()
		world.save_game()

func is_open() -> bool:
	return visible

func _on_tab_changed(tab: int) -> void:
	if not visible:
		return
	get_tree().paused = tab != TAB_INVENTORY     # the inventory does not pause the game (plan §4.1)
	_shade.color = Color(0, 0, 0, 0.3 if tab == TAB_INVENTORY else 0.55)
	inventory.active = tab == TAB_INVENTORY
	if tab != TAB_INVENTORY:
		inventory.cancel()
	close_chooser()
	_refresh()
	if tab == TAB_INVENTORY:
		inventory.grab_focus()
	else:
		_focus_first()

func switch_tab(step: int) -> void:
	if world:
		world.ui_sound("ui_tab")
	tabs.current_tab = wrapi(tabs.current_tab + step, 0, tabs.get_tab_count())

func _save_quit() -> void:
	close()
	if world:
		world.save_game()        # M4a: quitting from the menu keeps where you are (it used to rely on the last autosave)
	get_tree().quit()

func _focus_first() -> void:
	var page := tabs.get_current_tab_control()
	for n in page.find_children("*", "BaseButton", true, false):
		if (n as BaseButton).is_visible_in_tree() and not (n as BaseButton).disabled:
			(n as BaseButton).grab_focus()
			return

func _on_shade_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and inventory.active:
		inventory.outside_click()

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		var tab := -1
		if event.is_action_pressed("pause") or event.is_action_pressed("inventory"):
			tab = TAB_INVENTORY
		elif event.is_action_pressed("character"):
			tab = TAB_CHARACTER
		elif event.is_action_pressed("skills_menu"):
			tab = TAB_SKILLS
		if tab >= 0:
			if tab == TAB_INVENTORY:
				inventory.open("pot")
				inventory.active = true
			open(tab)
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		if inventory.active and inventory.cancel():
			pass                         # B first puts a held item back
		elif _choosing >= 0:
			close_chooser()
			_focus_first()
		else:
			close()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("menu_prev_tab") or event.is_action_pressed("menu_next_tab"):
		switch_tab(-1 if event.is_action_pressed("menu_prev_tab") else 1)
		get_viewport().set_input_as_handled()
	else:
		# I, C and K switch to their tab, or close it when it is already showing (Diablo IV's toggle).
		for pair: Array in [["inventory", TAB_INVENTORY], ["character", TAB_CHARACTER], ["skills_menu", TAB_SKILLS]]:
			if event.is_action_pressed(pair[0]):
				if tabs.current_tab == pair[1]:
					close()
				else:
					tabs.current_tab = pair[1]
				get_viewport().set_input_as_handled()
				return

func _process(_delta: float) -> void:
	if visible and tabs.current_tab == TAB_INVENTORY and not inventory.has_focus() and get_viewport().gui_get_focus_owner() == null:
		inventory.grab_focus()

# --- Skill slots --------------------------------------------------------------------------------

func open_chooser(i: int) -> void:
	_choosing = i
	world.ui_sound("ui_select")
	for c in _chooser.get_children():
		c.queue_free()
		_chooser.remove_child(c)
	_chooser_title.text = GameData.text("slots_pick") % _slot_label(i)
	var options: Array[String] = world.player.state.learned_actives()
	options.append("")
	for id in options:
		var b := Button.new()
		b.text = GameData.skill_name(id) if id != "" else GameData.text("slots_empty")
		var on := world.player.state.slot_of(id)
		if on >= 0:
			b.text += "   (now on %s)" % GameData.text(SLOT_NAMES[on])
		b.custom_minimum_size = Vector2(420, 40)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(func() -> void: choose(id))
		_chooser.add_child(b)
	var cancel := Button.new()
	cancel.text = GameData.text("slots_cancel")
	cancel.pressed.connect(func() -> void:
		close_chooser()
		_focus_first())
	_chooser.add_child(cancel)
	_chooser.visible = true
	(_chooser.get_child(0) as Button).grab_focus()

func close_chooser() -> void:
	_choosing = -1
	if _chooser:
		_chooser.visible = false
		_chooser_title.text = ""

## Puts `skill_id` on the slot being chosen. Refused in combat. Returns true if it was set.
func choose(skill_id: String) -> bool:
	if _choosing < 0:
		return false
	return assign(_choosing, skill_id)

func assign(i: int, skill_id: String) -> bool:
	if world.player.is_in_combat():
		_slot_note.text = GameData.text("msg_in_combat")
		world.ui_sound("ui_error")
		last_message = _slot_note.text
		close_chooser()
		return false
	var ok := world.player.state.assign_slot(i, skill_id)
	if ok:
		world.ui_sound("ui_select")
		_slot_note.text = GameData.text("msg_slot_set") % [GameData.skill_name(skill_id) if skill_id != "" else GameData.text("slots_empty"), _slot_label(i)]
		last_message = _slot_note.text
	close_chooser()
	_refresh()
	if _slot_buttons.size() > i:
		_slot_buttons[i].grab_focus()
	return ok

func _slot_label(i: int) -> String:
	var action := CharacterState.SLOT_ACTIONS[i]
	var pad := Bindings.label(action, true)
	var kbm := Bindings.label("move_click" if action == "basic_attack" else action, false)
	return "%s (%s / %s)" % [GameData.text(SLOT_NAMES[i]), pad, kbm]

# --- Options ------------------------------------------------------------------------------------

func cycle_filter() -> void:
	var st := world.player.state
	var order := CharacterState.FILTERS
	st.filter = order[wrapi(order.find(st.filter) + 1, 0, order.size())]
	world.ground.preset = st.filter
	world.ground.refilter()
	last_message = GameData.text("msg_filter") % GameData.text("filter_" + st.filter)
	if world.hud:
		world.hud.show_message(last_message)

func toggle_labels() -> void:
	var st := world.player.state
	st.labels = not st.labels
	last_message = GameData.text("msg_labels") % ("on" if st.labels else "off")
	if world.hud:
		world.hud.show_message(last_message)

# --- Refresh ------------------------------------------------------------------------------------

func _place_stat(stat: String) -> void:
	if world.player.state.place_stat(stat):
		world.ui_sound("ui_select")
		_refresh()

func _place_skill(id: String) -> void:
	if world.player.state.place_skill(id):
		world.ui_sound("ui_select")
		_refresh()

func _refresh() -> void:
	if world == null:
		return
	var p := world.player
	var st := p.state
	var cs := GameData.skill("clot_shards")
	var w := st.weapon_damage()
	var enh := (st.weapon().enhanced_damage() / 100.0) if st.weapon() else 0.0
	var lb := p.skills.leech_bolt_sheet()
	var lines: Array[String] = []
	lines.append("%s, level %d    XP %d / %d    Gold %d" % [GameData.text("class_leechwright"), st.level, st.xp, Rules.xp_for_level(st.level + 1), st.gold])
	lines.append("Life %d    %s %d (regains 2%% a second)    Defence %d (stops %d%% of a level %d blow)" % [int(p.max_life()), GameData.text("resource_warmth"), int(p.max_warmth()),
		int(st.defence()), int(round(100.0 * Rules.defence_reduction(st.defence(), st.level))), st.level])
	lines.append("%s (%s): %.1f-%.1f" % [GameData.skill_name("basic_attack"), st.weapon().display_name() if st.weapon() else "unarmed",
		Rules.attack_hit(w.x, st.stat("strength"), enh, st.mod("adds_fire_min"), 0.0, st.attack_gear()),
		Rules.attack_hit(w.y, st.stat("strength"), enh, st.mod("adds_fire_max"), 0.0, st.attack_gear())])
	lines.append("%s: %.1f-%.1f Blood    gear x%.2f" % [GameData.skill_name("leech_bolt"), lb[0], lb[1], lb[2]])
	if st.rank("open_vein") > 0:
		var ov := p.skills.open_vein_sheet()
		lines.append("%s: %.1f Blood a second, heals %.1f a second, %d %s a second    gear x%.2f" % [GameData.skill_name("open_vein"),
			ov[0], ov[1], int(ov[2]), GameData.text("resource_warmth"), ov[3]])
	if st.rank("clot_shards") > 0:
		var g := st.spell_gear("physical")
		lines.append("%s: %.1f-%.1f physical per shard    gear x%.2f" % [GameData.skill_name("clot_shards"), Rules.spell_hit(float(cs.damage[0]), float(cs.per_rank), st.rank("clot_shards"), st.synergy("clot_shards"), g),
			Rules.spell_hit(float(cs.damage[1]), float(cs.per_rank), st.rank("clot_shards"), st.synergy("clot_shards"), g), 1.0 + g])
	# M4b: the rest of the first-playable ten.
	var hb := GameData.skill("heartburst")
	if st.rank("heartburst") > 0:
		lines.append("%s: %.1f-%.1f Blood to each within 6 m" % [GameData.skill_name("heartburst"), p.skills.heartburst_hit(float(hb.damage[0])), p.skills.heartburst_hit(float(hb.damage[1]))])
	if st.rank("spine_wall") > 0:
		var sw := GameData.skill("spine_wall")
		lines.append("%s: %.1f m, %.1f-%.1f physical every 0.5 s" % [GameData.skill_name("spine_wall"), p.skills.spine_wall_length(), p.skills.spine_wall_hit(float(sw.damage[0])), p.skills.spine_wall_hit(float(sw.damage[1]))])
	if st.rank("clot_shell") > 0:
		lines.append("%s: absorbs %d for 20 s" % [GameData.skill_name("clot_shell"), int(p.skills.clot_shell_absorb())])
	if st.rank("red_thaw") > 0:
		lines.append("%s: %d%% of the corpse's life in 4 m" % [GameData.skill_name("red_thaw"), int(round(100.0 * p.skills.red_thaw_share()))])
	if st.rank("raise_wailer") > 0 or st.rank("raise_thrall") > 0:
		lines.append("Minions: Thralls %d of %d, Wailers %d of %d (16 at most)" % [p.skills.minion_count("raise_thrall"), p.skills.minion_limit("raise_thrall"),
			p.skills.minion_count("raise_wailer"), p.skills.minion_limit("raise_wailer")])
	var res: Array[String] = []
	for r: String in ["fire", "cold", "blood", "rot"]:
		res.append("%s %d%%" % [r.capitalize(), int(st.mod(r + "_resist") + st.mod("all_resist"))])
	lines.append("Resistances: " + ", ".join(res) + ("    Cast speed +%d%%" % int(st.mod("cast_speed")) if st.mod("cast_speed") > 0 else ""))
	lines.append(GameData.text("menu_points") % st.stat_points)
	_summary.text = "\n".join(lines)
	for stat: String in _stat_rows:
		var r: Array = _stat_rows[stat]
		var bonus := st.stat(stat) - int(st.stats[stat])
		(r[0] as Label).text = "%s  %d%s" % [GameData.text("stat_" + stat), st.stat(stat), (" (+%d)" % bonus) if bonus > 0 else ""]
		(r[1] as Button).disabled = st.stat_points <= 0
	_skill_points.text = GameData.text("menu_points") % st.skill_points
	for i in _slot_buttons.size():
		var id := st.slots[i]
		_slot_buttons[i].text = "%s\n%s" % [_slot_label(i), GameData.skill_name(id) if id != "" else GameData.text("slots_empty")]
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
	_feel_button.set_pressed_no_signal(Tuning.combat_feel)
	if _whiteout_button:
		_whiteout_button.set_pressed_no_signal(Tuning.whiteout)
	_filter_button.text = "%s: %s" % [GameData.text("opt_filter"), GameData.text("filter_" + st.filter)]
	_labels_button.text = "%s: %s" % [GameData.text("opt_labels"), "on" if st.labels else "off"]
