class_name GameMenu
extends CanvasLayer
## The menu (Start / Esc; I the inventory, C the character sheet, K the skills, J the Journal): Inventory (the paper doll,
## backpack and a side panel: Hearth-Pot, stash or the smith; scripts/ui/inventory_view.gd), Character (stats
## with + buttons, life, Warmth, Defence, damage per skill), Skills (the six skill slots, then the three tabs;
## every point is placed by hand, no hints), Options. Works on a gamepad: LB / RB switch tabs, d-pad or stick
## moves, A presses, B (or Start) closes. Every tab pauses the game, the inventory too (owner 2026-11-30; plan §4.1).
## While the menu is open it has the buttons: the hero does not act.

const TAB_INVENTORY := 0
const TAB_CHARACTER := 1
const TAB_SKILLS := 2
const TAB_JOURNAL := 3                ## M4f: quests, recipes, lore (J)
const TAB_OPTIONS := 4
const SLOT_NAMES: Array[String] = ["slot_name_basic", "slot_name_core", "slot_name_1", "slot_name_2", "slot_name_3", "slot_name_4"]

var world: GameWorld
var tabs: TabContainer
var inventory: InventoryView
var _shade: ColorRect
var character: CharacterView          ## S8: the Character tab
var skills: SkillsView                ## S9: the Skills tab
var journal: JournalView              ## M4f: the Journal tab
var options: OptionsView             ## the Options tab (scripts/ui/options_view.gd; values in the Settings autoload)
var last_message := ""

func bind(w: GameWorld) -> void:
	world = w
	if inventory:
		inventory.world = w
	if character:
		character.world = w
	if skills:
		skills.world = w
	if journal:
		journal.world = w
	if options:
		options.world = w

## S1 of the UI overhaul (UI_OVERHAUL_SPEC §3): one full-screen frame on a 1920 x 1080 reference (the project's
## canvas_items stretch scales it to the window, so 2560 x 1440 is the same layout, only sharper): the top bar, the body
## (32, 100, 1856, 880), a message strip and the hint bar (0, 1000, 1920, 80), all in one Theme (UiSkin).
const REF := Vector2(1920, 1080)
const BODY := Rect2(32, 100, 1856, 880)
const HINT_RECT := Rect2(0, 1000, 1920, 80)
const MSG_RECT := Rect2(0, 958, 1920, 38)
const MSG_TIME := 2.5

var frame: Control                 ## the 1920 x 1080 reference frame, centred in the viewport
var top_bar: MenuTopBar
var hint_bar: HintBar
var _frost: NinePatchRect
var _msg: Label
var _msg_t := 0.0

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
	# Rime frost in the outer margin, under the panels (it never lies over text or slots).
	_frost = NinePatchRect.new()
	_frost.name = "Frost"
	_frost.texture = UiSkin.texture("frost_edge")
	var fm := int(UiSkin.SLOTS.frost_edge.margin)
	_frost.patch_margin_left = fm
	_frost.patch_margin_right = fm
	_frost.patch_margin_top = fm
	_frost.patch_margin_bottom = fm
	_frost.draw_center = false
	_frost.set_anchors_preset(Control.PRESET_FULL_RECT)
	_frost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frost)
	frame = Control.new()
	frame.name = "Frame"
	frame.theme = UiSkin.theme()
	frame.set_anchors_preset(Control.PRESET_CENTER)
	frame.offset_left = -REF.x * 0.5
	frame.offset_top = -REF.y * 0.5
	frame.offset_right = REF.x * 0.5
	frame.offset_bottom = REF.y * 0.5
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)
	top_bar = MenuTopBar.new()
	top_bar.name = "TopBar"
	top_bar.position = Vector2.ZERO
	top_bar.size = Vector2(REF.x, MenuTopBar.H)
	top_bar.tab_clicked.connect(func(i: int) -> void:
		if world:
			world.ui_sound("ui_tab")
		go_tab(i))
	frame.add_child(top_bar)
	var body := Control.new()
	body.name = "Body"
	body.position = BODY.position
	body.size = BODY.size
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(body)
	tabs = TabContainer.new()
	tabs.tabs_visible = false
	tabs.set_anchors_preset(Control.PRESET_FULL_RECT)
	tabs.get_tab_bar().focus_mode = Control.FOCUS_NONE
	tabs.tab_changed.connect(_on_tab_changed)
	body.add_child(tabs)
	inventory = InventoryView.new()
	inventory.name = GameData.text("menu_inventory")
	inventory.world = world
	inventory.message.connect(show_message)
	tabs.add_child(inventory)
	character = CharacterView.new()
	character.name = GameData.text("menu_character")
	character.menu = self
	character.world = world
	tabs.add_child(character)
	skills = SkillsView.new()
	skills.name = GameData.text("menu_skills")
	skills.menu = self
	skills.world = world
	tabs.add_child(skills)
	journal = JournalView.new()
	journal.name = GameData.text("menu_journal")
	journal.menu = self
	journal.world = world
	tabs.add_child(journal)
	options = OptionsView.new()
	options.name = "OptionsView"
	options.menu = self
	options.world = world
	tabs.add_child(_page(GameData.text("menu_options"), options))
	Settings.changed.connect(func(section: String, _key: String) -> void:
		if section == "interface":
			apply_options())
	_msg = Label.new()
	_msg.name = "Message"
	_msg.position = MSG_RECT.position
	_msg.size = MSG_RECT.size
	_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_msg.add_theme_font_size_override("font_size", 20)
	_msg.add_theme_color_override("font_color", UiSkin.HEAD)
	_msg.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_msg.add_theme_constant_override("outline_size", 6)
	_msg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(_msg)
	hint_bar = HintBar.new()
	hint_bar.name = "HintBar"
	hint_bar.position = HINT_RECT.position
	hint_bar.size = HINT_RECT.size
	frame.add_child(hint_bar)
	apply_options()

## A tab page that is not custom-drawn: its content on a hide panel filling the body.
func _page(title: String, content: Control) -> PanelContainer:
	var p := PanelContainer.new()
	p.name = title
	p.add_child(content)
	p.draw.connect(func() -> void: UiSkin.draw_corners(p, Rect2(Vector2.ZERO, p.size), p.name == GameData.text("menu_character"), 64.0))
	return p

## The message strip above the hint bar (2.5 s; spec §3).
func show_message(t: String, time := MSG_TIME) -> void:
	last_message = t
	_msg.text = t
	_msg_t = time
	_msg.visible = true

## M4f playtest (owner 2026-12-02): quest news while the menu is open (a stoke in the pot) shows here, one after another,
## instead of on the HUD's line behind the menu.
var _queued: Array[String] = []

func queue_message(t: String) -> void:
	if _msg_t <= 0.0 and _queued.is_empty():
		show_message(t, 3.5)
	else:
		_queued.append(t)

## S10 (UI_OVERHAUL_SPEC §12): the accessibility options, now rows on Options > Interface and kept in the settings
## file (Settings "interface/..."; they used to last one session). Text size 100 / 125 / 150%, the rarity letters (D6:
## on) and the button glyphs (Xbox / PlayStation). They apply at once.
func set_text_size(k: float) -> void:
	Settings.set_value("interface", "text_size", k)

## M+KB pass (owner 2026-12-03): the game cursor's colour (Options > Interface; GameCursor redraws it).
func set_cursor_color(c: String) -> void:
	Settings.set_value("interface", "cursor_color", c)

func set_glyph_set(g: String) -> void:
	Settings.set_value("interface", "glyph_set", g)

## Applies the S10 options to every screen at once.
func apply_options() -> void:
	UiSkin.apply_options()
	_msg.add_theme_font_size_override("font_size", UiSkin.fs(20))
	for c: CanvasItem in [top_bar, hint_bar, inventory, inventory.card, character, skills, journal, options]:
		if c:
			c.queue_redraw()

## The switches that F-keys can also flip (F9, F10) show the current state (the Options rows read it when drawn).
func sync_switches() -> void:
	if options:
		options.queue_redraw()

# --- Open, close, tabs --------------------------------------------------------------------------

func open(tab := TAB_INVENTORY) -> void:
	if not visible and world:
		world.ui_sound("ui_open")
	visible = true
	if world:
		world.player.input_locked = true
		world.set_menu_open(true)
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
	character.active = false
	skills.active = false
	journal.active = false
	options.active = false
	options.menu_closed()
	close_chooser()
	visible = false
	get_tree().paused = false
	for t in _queued:                 # quest news not yet shown goes to the HUD's line
		if world and world.has_method("_say_quest"):
			world.call("_say_quest", t)
	_queued.clear()
	if world:
		world.set_menu_open(false)
		world.player.input_locked = false
		world.player.skills.block_held()
		world.save_game()

func is_open() -> bool:
	return visible

func _on_tab_changed(tab: int) -> void:
	if not visible:
		return
	get_tree().paused = true     # every tab pauses, the Inventory too (owner 2026-11-30: single-player; plan §4.1)
	_shade.color = Color(0, 0, 0, 0.3 if tab == TAB_INVENTORY else 0.55)
	inventory.active = tab == TAB_INVENTORY
	character.active = tab == TAB_CHARACTER
	skills.active = tab == TAB_SKILLS
	journal.active = tab == TAB_JOURNAL
	if tab == TAB_JOURNAL:
		journal.open()
	if tab == TAB_CHARACTER:
		character.open()
	if tab == TAB_SKILLS:
		skills.open()
	options.active = tab == TAB_OPTIONS
	if tab == TAB_OPTIONS:
		options.open()
	if tab != TAB_INVENTORY:
		inventory.cancel()
	close_chooser()
	_refresh()
	if tab == TAB_INVENTORY:
		inventory.grab_focus()
	elif tab == TAB_CHARACTER:
		character.grab_focus()
	elif tab == TAB_SKILLS:
		skills.grab_focus()
	elif tab == TAB_JOURNAL:
		journal.grab_focus()
	else:
		options.grab_focus()

func switch_tab(step: int) -> void:
	if world:
		world.ui_sound("ui_tab")
	go_tab(wrapi(tabs.current_tab + step, 0, tabs.get_tab_count()))

## Shows tab `i`; leaving Options with window values not applied yet asks Apply or Discard first.
func go_tab(i: int) -> void:
	if tabs.current_tab == TAB_OPTIONS and i != TAB_OPTIONS:
		options.ask_leave(func() -> void: tabs.current_tab = i)
	else:
		tabs.current_tab = i

func save_quit() -> void:
	close()
	if world:
		world.save_game()        # M4a: quitting from the menu keeps where you are (it used to rely on the last autosave)
	get_tree().quit()

func _on_shade_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and inventory.active:
		inventory.outside_click()

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		if _talking():
			return                       # the talk panel owns the buttons: Escape / B closes it, nothing opens over it
		var tab := -1
		if event.is_action_pressed("pause") or event.is_action_pressed("inventory"):
			tab = TAB_INVENTORY
		elif event.is_action_pressed("character"):
			tab = TAB_CHARACTER
		elif event.is_action_pressed("skills_menu"):
			tab = TAB_SKILLS
		elif event.is_action_pressed("journal"):
			tab = TAB_JOURNAL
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
		elif tabs.current_tab == TAB_SKILLS and skills.back():
			pass                         # B ends the slot prompt or the list first
		elif tabs.current_tab == TAB_OPTIONS and options.back():
			pass                         # B ends a rebind, answers the keep box ("go back") or the leave box first
		else:
			options.ask_leave(close)     # window values not applied yet: Apply or Discard first
		get_viewport().set_input_as_handled()
	elif options.active and options.modal():
		get_viewport().set_input_as_handled()   # a rebind or the keep box holds the buttons
	elif skills.active and skills.modal() and (event.is_action_pressed("menu_prev_tab") or event.is_action_pressed("menu_next_tab")):
		get_viewport().set_input_as_handled()   # RB is a slot's button while the prompt asks for one
	elif event.is_action_pressed("menu_prev_tab") or event.is_action_pressed("menu_next_tab"):
		switch_tab(-1 if event.is_action_pressed("menu_prev_tab") else 1)
		get_viewport().set_input_as_handled()
	else:
		# I, C and K switch to their tab, or close it when it is already showing (Diablo IV's toggle).
		for pair: Array in [["inventory", TAB_INVENTORY], ["character", TAB_CHARACTER], ["skills_menu", TAB_SKILLS], ["journal", TAB_JOURNAL]]:
			if event.is_action_pressed(pair[0]):
				if tabs.current_tab == pair[1]:
					close()
				else:
					go_tab(pair[1])
				get_viewport().set_input_as_handled()
				return

func _process(delta: float) -> void:
	if not visible:
		return
	# The play clock (PlayLog) keeps counting with the Inventory, Character or Skills tab open (they pause the world), as
	# menu time; the Options tab is the pause menu and stops it.
	if world and world.ticks_play_clock() and tabs.current_tab != TAB_OPTIONS:
		world.player.state.play.tick(clampf(delta, 0.0, 0.25), world.play_zone(), true)
	if tabs.current_tab == TAB_INVENTORY and not inventory.has_focus() and get_viewport().gui_get_focus_owner() == null:
		inventory.grab_focus()
	if tabs.current_tab == TAB_CHARACTER and get_viewport().gui_get_focus_owner() == null:
		character.grab_focus()
	if tabs.current_tab == TAB_SKILLS and get_viewport().gui_get_focus_owner() == null:
		skills.grab_focus()
	if tabs.current_tab == TAB_JOURNAL and get_viewport().gui_get_focus_owner() == null:
		journal.grab_focus()
	if tabs.current_tab == TAB_OPTIONS and get_viewport().gui_get_focus_owner() == null:
		options.grab_focus()
	if _msg_t > 0.0:
		_msg_t -= delta
		_msg.visible = _msg_t > 0.0
	elif not _queued.is_empty():
		show_message(_queued.pop_front(), 3.5)
	_shade.mouse_default_cursor_shape = inventory.mouse_default_cursor_shape if tabs.current_tab == TAB_INVENTORY else Control.CURSOR_ARROW
	refresh_frame()

func use_pad() -> bool:
	return world == null or world.player.device == Player.Device.PAD

## The top bar and the hint bar follow the tab, the cursor and the live bindings (called every frame while open).
func refresh_frame() -> void:
	var names: Array[String] = [GameData.text("menu_inventory"), GameData.text("menu_character"), GameData.text("menu_skills"), GameData.text("menu_journal"), GameData.text("menu_options")]
	var badges := {}
	var inf := ""
	if world:
		var st := world.player.state
		badges = {TAB_CHARACTER: st.stat_points, TAB_SKILLS: st.skill_points}
		inf = GameData.text("menu_level_gold") % [st.level, st.gold]
	top_bar.set_state(names, tabs.current_tab, badges, inf, use_pad())
	var ctx: Array = []
	match tabs.current_tab:
		TAB_INVENTORY: ctx = inventory.hints()
		TAB_CHARACTER: ctx = character.hints()
		TAB_SKILLS: ctx = skills.hints()
		TAB_JOURNAL: ctx = journal.hints()
		TAB_OPTIONS: ctx = options.hints()
	var glob: Array = []
	if tabs.current_tab == TAB_INVENTORY:
		glob = inventory.global_hints()
	var pad := use_pad()
	if tabs.current_tab == TAB_OPTIONS and options.boxed():
		# A box on Options (keep, Apply / Discard) holds the buttons: tabs do nothing and B / Start / Escape
		# only answer it.
		hint_bar.set_hints(ctx, [["ui_cancel", GameData.text("hint_back")]], pad)
		return
	glob.append([["menu_prev_tab", "menu_next_tab"], GameData.text("hint_tabs")])
	if not pad and Bindings.label("ui_cancel", false) == Bindings.label("pause", false):
		# M+KB pass (owner 2026-12-03, "Escape Back, Escape Close"): one key does both, so one entry, saying what it
		# will do now: Back while there is something to back out of (a held item, the skill prompt or list), else Close.
		glob.append(["ui_cancel", GameData.text("hint_back" if has_back() else "hint_close")])
	else:
		glob.append(["ui_cancel", GameData.text("hint_back")])
		glob.append(["pause", GameData.text("hint_close")])
	hint_bar.set_hints(ctx, glob, pad)

## True while B / Escape would back out of something before it closes the menu (see _unhandled_input).
func has_back() -> bool:
	if tabs.current_tab == TAB_INVENTORY and inventory.active and inventory.held != null:
		return true
	if tabs.current_tab == TAB_OPTIONS and options.modal():
		return true
	return tabs.current_tab == TAB_SKILLS and skills.modal()

# --- Skill slots --------------------------------------------------------------------------------

## The list chooser for slot `i` (the mouse's way and the fallback; D8). On the Skills tab's page.
func open_chooser(i: int) -> void:
	skills.open_chooser(i)

func close_chooser() -> void:
	if skills:
		skills.close_modal()

var _choosing: int:
	get: return skills.chooser if skills else -1

## Puts `skill_id` on the slot whose list is open. Refused in combat. Returns true if it was set.
func choose(skill_id: String) -> bool:
	if skills.chooser < 0:
		return false
	var i := skills.chooser
	skills.chooser = -1
	return assign(i, skill_id)

func assign(i: int, skill_id: String) -> bool:
	if world.player.is_in_combat():
		world.ui_sound("ui_error")
		show_message(GameData.text("msg_in_combat"))
		close_chooser()
		return false
	var ok := world.player.state.assign_slot(i, skill_id)
	if ok:
		world.ui_sound("ui_select")
		show_message(GameData.text("msg_slot_set") % [GameData.skill_name(skill_id) if skill_id != "" else GameData.text("slots_empty"), _slot_label(i)])
	close_chooser()
	_refresh()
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
	show_message(GameData.text("msg_filter") % GameData.text("filter_" + st.filter))
	if world.hud:
		world.hud.show_message(last_message)

func toggle_labels() -> void:
	var st := world.player.state
	st.labels = not st.labels
	show_message(GameData.text("msg_labels") % ("on" if st.labels else "off"))
	if world.hud:
		world.hud.show_message(last_message)

# --- Refresh ------------------------------------------------------------------------------------

func _place_stat(stat: String) -> void:
	if world.player.state.place_stat(stat):
		world.ui_sound("ui_select")
		_refresh()

func _refresh() -> void:
	if world == null:
		return
	if options:
		options.queue_redraw()

## True while a town person's talk panel is open (M4f): the menu neither opens over it nor takes its Escape.
func _talking() -> bool:
	var ow := world as Overworld
	return ow != null and ((ow.talk != null and ow.talk.is_open) or (ow.card != null and ow.card.is_open))
